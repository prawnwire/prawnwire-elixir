defmodule Prawnwire.Transport do
  @moduledoc false
  # One HTTP exchange at a time, no shared state. Every call builds its own request, so a client can be used from
  # many processes at once.

  alias Prawnwire.{Client, Error, Wire}

  @user_agent "prawnwire-elixir/" <> Mix.Project.config()[:version]

  @months %{
    "Jan" => 1,
    "Feb" => 2,
    "Mar" => 3,
    "Apr" => 4,
    "May" => 5,
    "Jun" => 6,
    "Jul" => 7,
    "Aug" => 8,
    "Sep" => 9,
    "Oct" => 10,
    "Nov" => 11,
    "Dec" => 12
  }

  @doc "GET with the query parameters that are set; the answer is converted with `Wire.from_wire/1`."
  @spec fetch(Client.t(), String.t(), keyword()) :: Prawnwire.result(term())
  def fetch(client, path, query \\ []), do: client |> request(:get, path, query: query) |> map(&Wire.from_wire/1)

  @doc "A request with a JSON body (or none); the answer is converted with `Wire.from_wire/1`."
  @spec submit(Client.t(), atom(), String.t(), map() | nil) :: Prawnwire.result(term())
  def submit(client, method, path, body \\ nil, headers \\ []),
    do: client |> request(method, path, body: body, headers: headers) |> map(&Wire.from_wire/1)

  @doc "Applies `fun` to the value of an `{:ok, value}`."
  @spec map(Prawnwire.result(term()), (term() -> term())) :: Prawnwire.result(term())
  def map({:ok, value}, fun), do: {:ok, fun.(value)}
  def map({:error, _error} = error, _fun), do: error

  @doc "The decoded JSON of a 2xx answer. `body` is sent as JSON when it is not `nil`."
  @spec request(Client.t(), atom(), String.t(), keyword()) :: Prawnwire.result(term())
  def request(client, method, path, opts \\ []) do
    with {:ok, response} <-
           exchange(
             client,
             method,
             path,
             Keyword.get(opts, :query, []),
             Keyword.get(opts, :body),
             {"application/json", Keyword.get(opts, :headers, [])}
           ) do
      case Jason.decode(response.body) do
        {:ok, decoded} ->
          {:ok, decoded}

        {:error, _reason} ->
          {:error,
           Error.new("The API answered with a body that is not valid JSON.",
             status: response.status,
             code: "invalid_response"
           )}
      end
    end
  end

  @doc "The raw bytes of a 2xx answer with its Content-Type and the file name of its Content-Disposition."
  @spec download(Client.t(), String.t()) :: Prawnwire.result(map())
  def download(client, path) do
    with {:ok, response} <- exchange(client, :get, path, [], nil, {"*/*", []}) do
      {:ok,
       %{
         content: response.body,
         content_type: header(response, "content-type"),
         filename: filename(header(response, "content-disposition"))
       }}
    end
  end

  defp exchange(client, method, path, query, body, accept) do
    options =
      Keyword.merge(client.req_options,
        method: method,
        url: client.base_url <> path <> Wire.query_string(query),
        headers: headers(client, body, accept),
        body: if(is_nil(body), do: nil, else: Jason.encode_to_iodata!(body)),
        # The client never retries on its own, and Req must hand over the bytes untouched.
        retry: false,
        redirect: false,
        decode_body: false,
        receive_timeout: if(client.timeout == 0, do: :infinity, else: client.timeout)
      )

    case run(options, client.timeout) do
      {:ok, %Req.Response{status: status} = response} when status in 200..299 ->
        {:ok, response}

      {:ok, %Req.Response{} = response} ->
        {:error, error_for(response)}

      {:error, :deadline} ->
        {:error, timeout(client, nil)}

      {:error, %Req.TransportError{reason: :timeout} = exception} ->
        {:error, timeout(client, exception)}

      {:error, exception} ->
        {:error,
         Error.new("Could not reach the Prawnwire API: #{Exception.message(exception)}",
           status: 0,
           code: "network_error",
           cause: exception
         )}
    end
  end

  defp headers(client, body, {accept, extra}) do
    base = [
      {"authorization", "Bearer " <> client.api_key},
      {"accept", accept},
      {"user-agent", @user_agent}
    ]

    base = Enum.map(extra, fn {name, value} -> {String.downcase(name), value} end) ++ base
    if is_nil(body), do: base, else: [{"content-type", "application/json"} | base]
  end

  # The timeout covers the whole exchange, body included, so the request runs in a process that is killed at the
  # deadline. Req's own receive_timeout only measures the silence between two chunks.
  defp run(options, 0), do: attempt(options)

  defp run(options, timeout) do
    task = Task.async(fn -> attempt(options) end)

    case Task.yield(task, timeout) || Task.shutdown(task, :brutal_kill) do
      {:ok, {:raised, exception, stacktrace}} -> reraise exception, stacktrace
      {:ok, result} -> result
      {:exit, reason} -> exit(reason)
      nil -> {:error, :deadline}
    end
  end

  defp attempt(options) do
    Req.request(options)
  rescue
    exception -> {:raised, exception, __STACKTRACE__}
  end

  defp timeout(client, cause) do
    Error.new("The request timed out after #{client.timeout} ms.", status: 0, code: "timeout", cause: cause)
  end

  # The error for a non-2xx answer: { "ErrorCode", "Message" }, { "error": { "code", "message" } } or neither.
  defp error_for(%Req.Response{status: status, body: body} = response) do
    {code, message} =
      case Jason.decode(body) do
        {:ok, %{"ErrorCode" => code} = decoded} when is_integer(code) ->
          {code, string_or(decoded["Message"], default_message(status))}

        {:ok, %{"error" => %{} = error}} ->
          {string_or(error["code"], "http_error"), string_or(error["message"], default_message(status))}

        _other ->
          {"http_error", default_message(status)}
      end

    retry_after = if status == 429, do: parse_retry_after(header(response, "retry-after")), else: nil
    Error.new(message, status: status, code: code, retry_after: retry_after)
  end

  defp default_message(status), do: "Request failed with status #{status}."

  defp string_or(value, _default) when is_binary(value), do: value
  defp string_or(_value, default), do: default

  defp header(response, name), do: response |> Req.Response.get_header(name) |> List.first()

  # Whole seconds from a number of seconds or an HTTP date; nil for anything else.
  defp parse_retry_after(nil), do: nil

  defp parse_retry_after(header) do
    value = String.trim(header)

    cond do
      value =~ ~r/\A\d+\z/ -> String.to_integer(value)
      date = parse_http_date(value) -> max(ceil(DateTime.diff(date, DateTime.utc_now(), :millisecond) / 1000), 0)
      true -> nil
    end
  end

  # An IMF-fixdate such as "Wed, 21 Oct 2015 07:28:00 GMT", or nil.
  defp parse_http_date(value) do
    with [_all, day, month, year, hour, minute, second] <-
           Regex.run(~r/\A[A-Za-z]{3}, (\d{2}) ([A-Za-z]{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2}) GMT\z/, value),
         {:ok, month} <- Map.fetch(@months, month),
         {:ok, naive} <-
           NaiveDateTime.new(
             String.to_integer(year),
             month,
             String.to_integer(day),
             String.to_integer(hour),
             String.to_integer(minute),
             String.to_integer(second)
           ) do
      DateTime.from_naive!(naive, "Etc/UTC")
    else
      _no_date -> nil
    end
  end

  # The file name of a Content-Disposition header, preferring the percent-encoded UTF-8 one.
  defp filename(nil), do: nil

  defp filename(header) do
    encoded_filename(header) || quoted_filename(header)
  end

  defp encoded_filename(header) do
    with [_all, encoded] <- Regex.run(~r/filename\*=UTF-8''([^;]+)/i, header),
         {:ok, decoded} <- percent_decode(encoded),
         true <- String.valid?(decoded) do
      decoded
    else
      _no_encoded_filename -> nil
    end
  end

  defp quoted_filename(header) do
    case Regex.run(~r/filename="([^"]*)"/i, header) do
      [_all, filename] -> filename
      nil -> nil
    end
  end

  defp percent_decode(value) do
    {:ok, URI.decode(value)}
  rescue
    ArgumentError -> :error
  end
end
