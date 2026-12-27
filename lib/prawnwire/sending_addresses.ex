defmodule Prawnwire.SendingAddresses do
  @moduledoc """
  The addresses a list can send from.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  The addresses Prawnwire sends from.
  """
  @spec list(Client.t()) :: Prawnwire.result(term())
  def list(%Client{} = client) do
    client |> Transport.fetch("/sending-addresses") |> Transport.map(&Wire.data/1)
  end
end
