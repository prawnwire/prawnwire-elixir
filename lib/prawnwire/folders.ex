defmodule Prawnwire.Folders do
  @moduledoc """
  Folders for campaigns, flows and components.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  Folders of a kind.

  Options: `:kind`. Required: `:kind`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def list(%Client{} = client, params) do
    p = Wire.params!(params, [:kind])
    Wire.require!(p, [:kind])
    client |> Transport.fetch("/folders", [{"kind", p[:kind]}]) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Create a folder.

  Keys: `:kind`, `:name`. Required: `:kind`, `:name`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params) do
    p = Wire.params!(params, [:kind, :name])
    Wire.require!(p, [:kind, :name])
    body = Wire.pick(p, [{"kind", :kind}, {"name", :name}])
    client |> Transport.submit(:post, "/folders", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Rename a folder.

  Keys: `:name`. Required: `:name`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec rename(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def rename(%Client{} = client, folder_id, params) do
    p = Wire.params!(params, [:name])
    Wire.require!(p, [:name])
    body = Wire.pick(p, [{"name", :name}])
    client |> Transport.submit(:patch, "/folders/#{Wire.encode(folder_id)}", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Delete a folder; its items stay.
  """
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(term())
  def delete(%Client{} = client, folder_id) do
    client |> Transport.submit(:delete, "/folders/#{Wire.encode(folder_id)}") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Move an item into a folder, or out.

  Keys: `:kind`, `:item_id`, `:folder_id`. Required: `:kind`, `:item_id`, `:folder_id`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec move(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def move(%Client{} = client, params) do
    p = Wire.params!(params, [:kind, :item_id, :folder_id])
    Wire.require!(p, [:kind, :item_id, :folder_id])
    body = Wire.pick(p, [{"kind", :kind}, {"item_id", :item_id}, {"folder_id", :folder_id}])
    client |> Transport.submit(:post, "/folders/move", body) |> Transport.map(&Wire.data/1)
  end
end
