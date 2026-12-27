defmodule Prawnwire.Forms do
  @moduledoc """
  Signup forms.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  Signup forms, each with its address.
  """
  @spec list(Client.t()) :: Prawnwire.result(term())
  def list(%Client{} = client) do
    client |> Transport.fetch("/forms") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Create a signup form.

  Keys: `:list_id`, `:form_slug`, `:fields`, `:allowed_origins`, `:confirmation_subject`, `:title`, `:extra_list_ids`. Required: `:list_id`, `:form_slug`, `:confirmation_subject`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params) do
    p =
      Wire.params!(params, [
        :list_id,
        :form_slug,
        :fields,
        :allowed_origins,
        :confirmation_subject,
        :title,
        :extra_list_ids
      ])

    Wire.require!(p, [:list_id, :form_slug, :confirmation_subject])

    body =
      Wire.pick(p, [
        {"list_id", :list_id},
        {"form_slug", :form_slug},
        {"fields", :fields},
        {"allowed_origins", :allowed_origins},
        {"confirmation_subject", :confirmation_subject},
        {"title", :title},
        {"extra_list_ids", :extra_list_ids}
      ])

    client |> Transport.submit(:post, "/forms", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Change a signup form.

  Keys: `:fields`, `:allowed_origins`, `:confirmation_subject`, `:title`, `:extra_list_ids`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec update(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def update(%Client{} = client, form_id, params \\ %{}) do
    p = Wire.params!(params, [:fields, :allowed_origins, :confirmation_subject, :title, :extra_list_ids])

    body =
      Wire.pick(p, [
        {"fields", :fields},
        {"allowed_origins", :allowed_origins},
        {"confirmation_subject", :confirmation_subject},
        {"title", :title},
        {"extra_list_ids", :extra_list_ids}
      ])

    client |> Transport.submit(:patch, "/forms/#{Wire.encode(form_id)}", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Delete a signup form.
  """
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(term())
  def delete(%Client{} = client, form_id) do
    client |> Transport.submit(:delete, "/forms/#{Wire.encode(form_id)}") |> Transport.map(&Wire.data/1)
  end
end
