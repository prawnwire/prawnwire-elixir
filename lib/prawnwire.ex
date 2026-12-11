defmodule Prawnwire do
  @moduledoc """
  The official Elixir client for the [Prawnwire](https://prawnwire.com) email send API.

  Build a client once and pass it to the functions of the resource modules:

      client = Prawnwire.client(api_key: "pw_live_...")

      {:ok, sent} =
        Prawnwire.Emails.send(client, %{
          from: "Ada <ada@example.com>",
          to: "grace@example.org",
          subject: "Welcome",
          text: "Hi Grace, welcome aboard."
        })

      sent.message_id

  Every call returns `{:ok, result}` or `{:error, %Prawnwire.Error{}}`. Results are plain maps with snake case atom
  keys. The client never retries a request on its own.

  ## Configuration

  `client/1` takes these options. Each falls back to the application configuration, then to a default:

    * `:api_key` - a `pw_live_...` or `pw_test_...` key. Also read from `config :prawnwire, :api_key` and, when that is
      not set either, from the `PRAWNWIRE_API_KEY` environment variable.
    * `:base_url` - defaults to `https://api.prawnwire.com/v1`.
    * `:timeout` - milliseconds for the whole exchange, response body included. Defaults to `30_000`; `0` turns the
      timeout off.
    * `:req_options` - extra options for `Req.request/1`, such as `:connect_options` or `:plug` in tests. The options
      this package depends on (retries off, raw bodies, headers, URL) cannot be overridden.

  ```elixir
  # config/runtime.exs
  config :prawnwire, api_key: System.fetch_env!("PRAWNWIRE_API_KEY"), timeout: 10_000
  ```
  """

  alias Prawnwire.{Client, Error, Transport}

  @default_base_url "https://api.prawnwire.com/v1"
  @default_timeout 30_000

  @typedoc "What a call returns: the result, or a `Prawnwire.Error`."
  @type result(value) :: {:ok, value} | {:error, Error.t()}

  @typedoc "The arguments of a call: a map or a keyword list with atom keys."
  @type params :: map() | keyword()

  @doc """
  Builds a client.

  See the module documentation for the options. Raises `Prawnwire.Error` with the code `"missing_api_key"` (and
  status `0`) when there is no API key, and `ArgumentError` for an option that does not exist.

  ## Examples

      client = Prawnwire.client(api_key: "pw_live_...")
      client = Prawnwire.client()   # from config :prawnwire or PRAWNWIRE_API_KEY
  """
  @spec client(keyword()) :: Client.t()
  def client(opts \\ []) do
    opts = Keyword.validate!(opts, [:api_key, :base_url, :timeout, :req_options])

    key = (opts[:api_key] || config(:api_key) || System.get_env("PRAWNWIRE_API_KEY") || "") |> String.trim()

    if key == "" do
      raise Error.new(
              "No API key. Pass one to Prawnwire.client(api_key: ...) or set the PRAWNWIRE_API_KEY environment " <>
                "variable. You can also set config :prawnwire, api_key: ... in your application configuration.",
              status: 0,
              code: "missing_api_key"
            )
    end

    %Client{
      api_key: key,
      base_url: (opts[:base_url] || config(:base_url) || @default_base_url) |> String.trim_trailing("/"),
      timeout: Keyword.get_lazy(opts, :timeout, fn -> config(:timeout, @default_timeout) end),
      req_options: opts[:req_options] || config(:req_options, [])
    }
  end

  @doc """
  The organization and key this client is authenticated as.

  Returns `{:ok, %{org: %{id:, name:, slug:}, key: %{id:, name:, prefix:, scopes:, test:, allowed_ips:,
  allowed_domains:}}}`.
  """
  @spec me(Client.t()) :: result(map())
  def me(%Client{} = client), do: Transport.fetch(client, "/me")

  defp config(key, default \\ nil), do: Application.get_env(:prawnwire, key, default)
end
