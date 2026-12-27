defmodule Prawnwire.Segments do
  @moduledoc """
  Saved segments of a list.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  A list's segments.

  Options: `:list_id`. Required: `:list_id`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def list(%Client{} = client, params) do
    p = Wire.params!(params, [:list_id])
    Wire.require!(p, [:list_id])
    client |> Transport.fetch("/segments", [{"list_id", p[:list_id]}]) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Save a segment.

  Keys: `:list_id`, `:name`, `:criteria`. Required: `:list_id`, `:name`, `:criteria`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params) do
    p = Wire.params!(params, [:list_id, :name, :criteria])
    Wire.require!(p, [:list_id, :name, :criteria])
    body = Wire.pick(p, [{"list_id", :list_id}, {"name", :name}, {"criteria", :criteria}])
    client |> Transport.submit(:post, "/segments", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Count who criteria match, before saving.

  Keys: `:list_id`, `:criteria`. Required: `:list_id`, `:criteria`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec count(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def count(%Client{} = client, params) do
    p = Wire.params!(params, [:list_id, :criteria])
    Wire.require!(p, [:list_id, :criteria])
    body = Wire.pick(p, [{"list_id", :list_id}, {"criteria", :criteria}])
    client |> Transport.submit(:post, "/segments/count", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Change a segment.

  Keys: `:name`, `:criteria`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec update(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def update(%Client{} = client, segment_id, params \\ %{}) do
    p = Wire.params!(params, [:name, :criteria])
    body = Wire.pick(p, [{"name", :name}, {"criteria", :criteria}])
    client |> Transport.submit(:patch, "/segments/#{Wire.encode(segment_id)}", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Delete a segment no campaign, flow or goal uses.
  """
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(term())
  def delete(%Client{} = client, segment_id) do
    client |> Transport.submit(:delete, "/segments/#{Wire.encode(segment_id)}") |> Transport.map(&Wire.data/1)
  end
end
