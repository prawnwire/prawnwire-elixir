defmodule Prawnwire.MockServer do
  @moduledoc """
  A real HTTP server on `127.0.0.1` and a free port, for the conformance cases (section 3 of the conformance README).

  It is armed with the `request` the SDK must send and the `response` to answer with. A request that differs from the
  expectation is recorded as a mismatch and answered with `599`. Every request is recorded either way.
  """

  @enforce_keys [:agent, :bandit, :base_url]
  defstruct [:agent, :bandit, :base_url]

  @type t :: %__MODULE__{}

  @doc "Starts a server. `request` is the case's `request` object or `nil` to only record; `response` the case's."
  @spec start(map() | nil, map() | nil) :: t()
  def start(request, response) do
    {:ok, agent} = Agent.start_link(fn -> %{request: request, response: response, seen: [], mismatches: []} end)

    {:ok, bandit} =
      Bandit.start_link(
        plug: {__MODULE__.Handler, agent},
        port: 0,
        ip: :loopback,
        startup_log: false,
        thousand_island_options: [shutdown_timeout: 0]
      )

    {:ok, {_ip, port}} = ThousandIsland.listener_info(bandit)
    %__MODULE__{agent: agent, bandit: bandit, base_url: "http://127.0.0.1:#{port}/v1"}
  end

  @doc "Stops the server, dropping any connection it holds open."
  @spec stop(t()) :: :ok
  def stop(%__MODULE__{agent: agent, bandit: bandit}) do
    Supervisor.stop(bandit)
    Agent.stop(agent)
  end

  @doc "The requests received, oldest first."
  @spec requests(t()) :: [map()]
  def requests(%__MODULE__{agent: agent}), do: agent |> Agent.get(& &1.seen) |> Enum.reverse()

  @doc "The reasons the requests received did not match the expectation."
  @spec mismatches(t()) :: [String.t()]
  def mismatches(%__MODULE__{agent: agent}), do: agent |> Agent.get(& &1.mismatches) |> Enum.reverse()

  defmodule Handler do
    @moduledoc false
    @behaviour Plug

    import Plug.Conn

    @impl Plug
    def init(agent), do: agent

    @impl Plug
    def call(conn, agent) do
      {:ok, body, conn} = read_body(conn)
      seen = seen(conn, body)
      state = Agent.get_and_update(agent, fn state -> {state, %{state | seen: [seen | state.seen]}} end)

      case verify(state.request, seen) do
        :ok ->
          respond(conn, state.response)

        {:mismatch, reason} ->
          Agent.update(agent, fn state -> %{state | mismatches: [reason | state.mismatches]} end)
          conn |> put_resp_content_type("application/json") |> send_resp(599, Jason.encode!(%{mismatch: reason}))
      end
    end

    defp seen(conn, body) do
      %{
        method: conn.method,
        path: conn.request_path,
        query: conn.query_string |> URI.query_decoder() |> Enum.to_list(),
        headers: conn.req_headers,
        body: body
      }
    end

    # ---- the expectation ----

    defp verify(nil, _seen), do: :ok

    defp verify(request, seen) do
      Enum.find_value(
        [
          &check_method/2,
          &check_path/2,
          &check_query/2,
          &check_headers/2,
          &check_body/2
        ],
        :ok,
        fn check -> check.(request, seen) end
      )
    end

    defp check_method(request, seen) do
      if seen.method != request["method"], do: {:mismatch, "method #{seen.method}, expected #{request["method"]}"}
    end

    defp check_path(request, seen) do
      expected = "/v1" <> request["path"]
      if seen.path != expected, do: {:mismatch, "path #{seen.path}, expected #{expected}"}
    end

    defp check_query(request, seen) do
      pairs = seen.query
      keys = Enum.map(pairs, &elem(&1, 0))
      expected = request["query"] || %{}
      matches = request["queryMatches"] || %{}
      allowed = Map.keys(expected) ++ Map.keys(matches)

      cond do
        keys != Enum.uniq(keys) ->
          {:mismatch, "repeated query parameter in #{inspect(pairs)}"}

        Enum.sort(keys) != Enum.sort(allowed) ->
          {:mismatch, "query keys #{inspect(Enum.sort(keys))}, expected #{inspect(Enum.sort(allowed))}"}

        true ->
          query = Map.new(pairs)

          Enum.find_value(expected, fn {key, value} ->
            if query[key] != to_string(value), do: {:mismatch, "query #{key}=#{query[key]}, expected #{value}"}
          end) ||
            Enum.find_value(matches, fn {key, pattern} ->
              unless Regex.match?(Regex.compile!(pattern), query[key]),
                do: {:mismatch, "query #{key}=#{query[key]} does not match #{pattern}"}
            end)
      end
    end

    defp check_headers(request, seen) do
      Enum.find_value(request["headers"] || %{}, fn {name, value} ->
        actual = header(seen, name)

        actual =
          if String.downcase(name) == "content-type",
            do: String.replace(actual || "", "; charset=utf-8", ""),
            else: actual

        if actual != value, do: {:mismatch, "header #{name} is #{inspect(actual)}, expected #{inspect(value)}"}
      end) ||
        Enum.find_value(request["headersMatch"] || %{}, fn {name, pattern} ->
          unless Regex.match?(Regex.compile!(pattern), header(seen, name) || ""),
            do: {:mismatch, "header #{name} is #{inspect(header(seen, name))}, expected to match #{pattern}"}
        end)
    end

    defp header(seen, name) do
      Enum.find_value(seen.headers, fn {key, value} -> if key == String.downcase(name), do: value end)
    end

    defp check_body(request, seen) do
      if Map.has_key?(request, "body") do
        case Jason.decode(seen.body) do
          {:ok, decoded} ->
            if decoded != request["body"],
              do: {:mismatch, "body #{seen.body}, expected #{Jason.encode!(request["body"])}"}

          {:error, _reason} ->
            {:mismatch, "body is not JSON: #{inspect(seen.body)}"}
        end
      else
        if seen.body != "", do: {:mismatch, "body #{inspect(seen.body)}, expected none"}
      end
    end

    # ---- the answer ----

    defp respond(_conn, %{"behavior" => "closeConnection"}), do: Process.exit(self(), :kill)

    defp respond(conn, %{"behavior" => "hang"}) do
      # Holds the connection open until the server is stopped, which kills this process.
      receive do
        {:never, _message} -> conn
      end
    end

    defp respond(conn, response) do
      conn =
        Enum.reduce(response["headers"] || %{}, conn, fn {name, value}, conn ->
          if String.downcase(name) == "content-length",
            do: conn,
            else: put_resp_header(conn, String.downcase(name), value)
        end)

      body =
        cond do
          Map.has_key?(response, "body") -> Jason.encode!(response["body"])
          Map.has_key?(response, "bodyText") -> response["bodyText"]
          Map.has_key?(response, "bodyBase64") -> Base.decode64!(response["bodyBase64"])
        end

      send_resp(conn, response["status"], body)
    end
  end
end
