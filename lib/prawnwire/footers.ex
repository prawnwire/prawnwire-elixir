defmodule Prawnwire.Footers do
  @moduledoc """
  Email footers.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  List footers.
  """
  @spec list(Client.t()) :: Prawnwire.result(term())
  def list(%Client{} = client) do
    client |> Transport.fetch("/footers") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Create a footer.

  Keys: `:name`, `:placement`, `:list_blocks`, `:all_blocks`. Required: `:name`, `:list_blocks`, `:all_blocks`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params) do
    p = Wire.params!(params, [:name, :placement, :list_blocks, :all_blocks])
    Wire.require!(p, [:name, :list_blocks, :all_blocks])

    body =
      Wire.pick(p, [
        {"name", :name},
        {"placement", :placement},
        {"list_blocks", :list_blocks},
        {"all_blocks", :all_blocks}
      ])

    client |> Transport.submit(:post, "/footers", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Change a footer and the emails that use it.

  Keys: `:name`, `:placement`, `:list_blocks`, `:all_blocks`, `:revision`. Required: `:revision`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec update(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def update(%Client{} = client, footer_id, params) do
    p = Wire.params!(params, [:name, :placement, :list_blocks, :all_blocks, :revision])
    Wire.require!(p, [:revision])

    body =
      Wire.pick(p, [
        {"name", :name},
        {"placement", :placement},
        {"list_blocks", :list_blocks},
        {"all_blocks", :all_blocks},
        {"revision", :revision}
      ])

    client |> Transport.submit(:patch, "/footers/#{Wire.encode(footer_id)}", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Delete a footer.
  """
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(term())
  def delete(%Client{} = client, footer_id) do
    client |> Transport.submit(:delete, "/footers/#{Wire.encode(footer_id)}") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Make a footer the organization's default.
  """
  @spec set_default(Client.t(), String.t()) :: Prawnwire.result(term())
  def set_default(%Client{} = client, footer_id) do
    client |> Transport.submit(:post, "/footers/#{Wire.encode(footer_id)}/default") |> Transport.map(&Wire.data/1)
  end
end
