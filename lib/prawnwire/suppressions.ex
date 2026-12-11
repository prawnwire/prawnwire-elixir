defmodule Prawnwire.Suppressions do
  @moduledoc """
  Addresses the organization will not send to, on the `outbound` stream.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @path "/message-streams/outbound/suppressions"

  @doc """
  The suppressed addresses: `{:ok, [%{email_address:, suppression_reason:, origin:, created_at:}]}`. Needs `email:read`.

  Options: `:reason` and `:origin` (the API's names, such as `"HardBounce"` and `"Recipient"`), `:from_date` and
  `:to_date` (a `DateTime` or an ISO 8601 string) and `:email_address`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result([map()])
  def list(%Client{} = client, opts \\ []) do
    p = Wire.params!(opts, [:reason, :origin, :from_date, :to_date, :email_address])

    client
    |> Transport.fetch("#{@path}/dump",
      SuppressionReason: p[:reason],
      Origin: p[:origin],
      fromdate: p[:from_date],
      todate: p[:to_date],
      EmailAddress: p[:email_address]
    )
    |> Transport.map(& &1.suppressions)
  end

  @doc """
  Suppresses addresses (a string or a list of strings).

  Returns `{:ok, [%{email_address:, status:, message:}]}`, one per address; an address that is not valid has the
  status `"Failed"`. Needs `email:send`.
  """
  @spec create(Client.t(), String.t() | [String.t()]) :: Prawnwire.result([map()])
  def create(%Client{} = client, addresses), do: change(client, @path, addresses)

  @doc """
  Reactivates addresses so mail to them is sent again. Same result as `create/2`. Needs `email:send`.
  """
  @spec delete(Client.t(), String.t() | [String.t()]) :: Prawnwire.result([map()])
  def delete(%Client{} = client, addresses), do: change(client, "#{@path}/delete", addresses)

  defp change(client, path, addresses) do
    entries = for address <- List.wrap(addresses), do: %{"EmailAddress" => address}

    client
    |> Transport.submit(:post, path, %{"Suppressions" => entries})
    |> Transport.map(& &1.suppressions)
  end
end
