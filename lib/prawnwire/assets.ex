defmodule Prawnwire.Assets do
  @moduledoc """
  Images for emails.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  Page the image library, newest first.

  Options: `:limit`, `:offset`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def list(%Client{} = client, params \\ %{}) do
    p = Wire.params!(params, [:limit, :offset])
    client |> Transport.fetch("/assets", [{"limit", p[:limit]}, {"offset", p[:offset]}]) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Upload an image, prepared for email.

  Keys: `:name`, `:alt`, `:data`. Required: `:name`, `:alt`, `:data`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec upload(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def upload(%Client{} = client, params) do
    p = Wire.params!(params, [:name, :alt, :data])
    Wire.require!(p, [:name, :alt, :data])
    body = Wire.pick(p, [{"name", :name}, {"alt", :alt}, {"data", :data}])
    client |> Transport.submit(:post, "/assets", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Change an image's name or alt text.

  Keys: `:name`, `:alt`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec update(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def update(%Client{} = client, asset_id, params \\ %{}) do
    p = Wire.params!(params, [:name, :alt])
    body = Wire.pick(p, [{"name", :name}, {"alt", :alt}])
    client |> Transport.submit(:patch, "/assets/#{Wire.encode(asset_id)}", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Remove an image from the library.
  """
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(term())
  def delete(%Client{} = client, asset_id) do
    client |> Transport.submit(:delete, "/assets/#{Wire.encode(asset_id)}") |> Transport.map(&Wire.data/1)
  end
end
