defmodule Prawnwire.Themes do
  @moduledoc """
  Email themes.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  List themes.
  """
  @spec list(Client.t()) :: Prawnwire.result(term())
  def list(%Client{} = client) do
    client |> Transport.fetch("/themes") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Create a theme.

  Keys: `:name`, `:style`. Required: `:name`, `:style`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params) do
    p = Wire.params!(params, [:name, :style])
    Wire.require!(p, [:name, :style])
    body = Wire.pick(p, [{"name", :name}, {"style", :style}])
    client |> Transport.submit(:post, "/themes", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Change a theme and restyle the emails built with it.

  Keys: `:name`, `:style`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec update(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def update(%Client{} = client, theme_id, params \\ %{}) do
    p = Wire.params!(params, [:name, :style])
    body = Wire.pick(p, [{"name", :name}, {"style", :style}])
    client |> Transport.submit(:patch, "/themes/#{Wire.encode(theme_id)}", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Delete a theme.
  """
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(term())
  def delete(%Client{} = client, theme_id) do
    client |> Transport.submit(:delete, "/themes/#{Wire.encode(theme_id)}") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Make a theme the one new emails start with.
  """
  @spec set_default(Client.t(), String.t()) :: Prawnwire.result(term())
  def set_default(%Client{} = client, theme_id) do
    client |> Transport.submit(:post, "/themes/#{Wire.encode(theme_id)}/default") |> Transport.map(&Wire.data/1)
  end
end
