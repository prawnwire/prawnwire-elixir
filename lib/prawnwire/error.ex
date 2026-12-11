defmodule Prawnwire.Error do
  @moduledoc """
  The one error this package returns for a failed call.

  Every function that talks to the API returns `{:error, %Prawnwire.Error{}}` on failure. `Prawnwire.client/1` raises
  the same struct when there is no API key.

    * `:status` is the HTTP status, or `0` when no response arrived (network failure, timeout) or the request never
      left the client (missing API key).
    * `:code` is the API's string code (`"unauthorized"`, `"daily_cap"`), the email style `ErrorCode` number (`10`,
      `300`, `400`, ...), or one of the client's own strings: `"missing_api_key"`, `"network_error"`, `"timeout"`,
      `"invalid_response"` and `"http_error"`.
    * `:message` is a human readable message.
    * `:retry_after` is the number of seconds from the `Retry-After` header of an HTTP 429, or `nil`. The client never
      sleeps or retries because of it; that is up to you.
    * `:cause` is the underlying exception for `"network_error"` and `"timeout"`, or `nil`.

  ## Example

      case Prawnwire.Emails.send(client, message) do
        {:ok, sent} -> sent.message_id
        {:error, %Prawnwire.Error{status: 429, retry_after: seconds}} -> {:retry_in, seconds}
        {:error, %Prawnwire.Error{code: 405}} -> :daily_limit_reached
        {:error, %Prawnwire.Error{} = error} -> raise error
      end
  """

  defexception [:status, :code, :message, :retry_after, :cause]

  @type t :: %__MODULE__{
          status: non_neg_integer(),
          code: integer() | String.t(),
          message: String.t(),
          retry_after: non_neg_integer() | nil,
          cause: Exception.t() | nil
        }

  @doc false
  @spec new(String.t(), keyword()) :: t()
  def new(message, fields) do
    struct!(__MODULE__, [message: message, retry_after: nil, cause: nil] ++ fields)
  end
end
