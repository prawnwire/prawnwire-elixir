defmodule Prawnwire.Templates do
  @moduledoc """
  Your own templates, for sending with `Prawnwire.Emails.send_with_template/2`. Needs the `templates` scope.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  List templates.

  Options: `:count`, `:offset`, `:template_type`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def list(%Client{} = client, params \\ %{}) do
    p = Wire.params!(params, [:count, :offset, :template_type])

    client
    |> Transport.fetch("/templates", [{"Count", p[:count]}, {"Offset", p[:offset]}, {"TemplateType", p[:template_type]}])
    |> Transport.map(&Wire.data/1)
  end

  @doc """
  Create a template.

  Keys: `:name`, `:alias`, `:subject`, `:html_body`, `:text_body`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params \\ %{}) do
    p = Wire.params!(params, [:name, :alias, :subject, :html_body, :text_body])

    body =
      Wire.pick(p, [
        {"Name", :name},
        {"Alias", :alias},
        {"Subject", :subject},
        {"HtmlBody", :html_body},
        {"TextBody", :text_body}
      ])

    client |> Transport.submit(:post, "/templates", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Validate template content.

  Keys: `:subject`, `:html_body`, `:text_body`, `:test_render_model`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec validate(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def validate(%Client{} = client, params \\ %{}) do
    p = Wire.params!(params, [:subject, :html_body, :text_body, :test_render_model])

    body =
      Wire.pick(p, [
        {"Subject", :subject},
        {"HtmlBody", :html_body},
        {"TextBody", :text_body},
        {"TestRenderModel", :test_render_model}
      ])

    client |> Transport.submit(:post, "/templates/validate", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Counts for a template.
  """
  @spec stats(Client.t(), String.t()) :: Prawnwire.result(term())
  def stats(%Client{} = client, template_id_or_alias) do
    client |> Transport.fetch("/templates/#{Wire.encode(template_id_or_alias)}/stats") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Get a template.
  """
  @spec get(Client.t(), String.t()) :: Prawnwire.result(term())
  def get(%Client{} = client, template_id_or_alias) do
    client |> Transport.fetch("/templates/#{Wire.encode(template_id_or_alias)}") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Edit a template.

  Keys: `:name`, `:alias`, `:subject`, `:html_body`, `:text_body`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec edit(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def edit(%Client{} = client, template_id_or_alias, params \\ %{}) do
    p = Wire.params!(params, [:name, :alias, :subject, :html_body, :text_body])

    body =
      Wire.pick(p, [
        {"Name", :name},
        {"Alias", :alias},
        {"Subject", :subject},
        {"HtmlBody", :html_body},
        {"TextBody", :text_body}
      ])

    client
    |> Transport.submit(:put, "/templates/#{Wire.encode(template_id_or_alias)}", body)
    |> Transport.map(&Wire.data/1)
  end

  @doc """
  Delete a template.
  """
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(term())
  def delete(%Client{} = client, template_id_or_alias) do
    client
    |> Transport.submit(:delete, "/templates/#{Wire.encode(template_id_or_alias)}")
    |> Transport.map(&Wire.data/1)
  end
end
