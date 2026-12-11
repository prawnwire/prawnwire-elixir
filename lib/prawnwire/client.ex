defmodule Prawnwire.Client do
  @moduledoc """
  A configured Prawnwire client. Build one with `Prawnwire.client/1`.

  A client is an immutable struct that holds no per-request state, so it is safe to share between processes. Its
  API key is redacted when you `inspect` it.
  """

  @enforce_keys [:api_key, :base_url, :timeout]
  defstruct [:api_key, :base_url, :timeout, req_options: []]

  @typedoc "A client. Its fields are private: build it with `Prawnwire.client/1`."
  @type t :: %__MODULE__{
          api_key: String.t(),
          base_url: String.t(),
          timeout: non_neg_integer(),
          req_options: keyword()
        }

  defimpl Inspect do
    def inspect(client, _opts) do
      "#Prawnwire.Client<base_url: #{Kernel.inspect(client.base_url)}, timeout: #{client.timeout}, " <>
        "api_key: [REDACTED]>"
    end
  end
end
