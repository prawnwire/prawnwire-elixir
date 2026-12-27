defmodule Prawnwire.Components do
  @moduledoc """
  Reusable blocks for emails.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  List components.

  Options: `:folder_id`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def list(%Client{} = client, params \\ %{}) do
    p = Wire.params!(params, [:folder_id])
    client |> Transport.fetch("/components", [{"folder_id", p[:folder_id]}]) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Create a component.

  Keys: `:name`, `:blocks`. Required: `:name`, `:blocks`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params) do
    p = Wire.params!(params, [:name, :blocks])
    Wire.require!(p, [:name, :blocks])
    body = Wire.pick(p, [{"name", :name}, {"blocks", :blocks}])
    client |> Transport.submit(:post, "/components", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  A component and where it is used.
  """
  @spec get(Client.t(), String.t()) :: Prawnwire.result(term())
  def get(%Client{} = client, component_id) do
    client |> Transport.fetch("/components/#{Wire.encode(component_id)}") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Change a component and its unedited copies.

  Keys: `:name`, `:blocks`, `:confirm`, `:revision`. Required: `:revision`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec update(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def update(%Client{} = client, component_id, params) do
    p = Wire.params!(params, [:name, :blocks, :confirm, :revision])
    Wire.require!(p, [:revision])
    body = Wire.pick(p, [{"name", :name}, {"blocks", :blocks}, {"confirm", :confirm}, {"revision", :revision}])
    client |> Transport.submit(:patch, "/components/#{Wire.encode(component_id)}", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Delete a component.
  """
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(term())
  def delete(%Client{} = client, component_id) do
    client |> Transport.submit(:delete, "/components/#{Wire.encode(component_id)}") |> Transport.map(&Wire.data/1)
  end
end
