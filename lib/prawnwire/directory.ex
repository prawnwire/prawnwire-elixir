defmodule Prawnwire.Domains do
  @moduledoc """
  The organization's mail domains. Needs the `domains:read` scope.
  """

  alias Prawnwire.{Client, Transport}

  @doc "The domains: `{:ok, [%{domain:, status:, verified_at:, created_at:}]}`."
  @spec list(Client.t()) :: Prawnwire.result([map()])
  def list(%Client{} = client), do: client |> Transport.fetch("/domains") |> Transport.map(& &1.data)
end

defmodule Prawnwire.Members do
  @moduledoc """
  The organization's members. Needs the `members:read` scope.
  """

  alias Prawnwire.{Client, Transport}

  @doc "The members: `{:ok, [%{email:, name:, role:, joined_at:}]}`."
  @spec list(Client.t()) :: Prawnwire.result([map()])
  def list(%Client{} = client), do: client |> Transport.fetch("/members") |> Transport.map(& &1.data)
end

defmodule Prawnwire.Plans do
  @moduledoc """
  The public plans and newsletter tiers. Needs no scope.
  """

  alias Prawnwire.{Client, Transport}

  @doc """
  The plans: `{:ok, %{plans: [...], newsletter_tiers: [...], newsletter_larger_volumes: %{contact_sales:,
  above_contacts:}}}`.
  """
  @spec list(Client.t()) :: Prawnwire.result(map())
  def list(%Client{} = client) do
    client |> Transport.fetch("/plans") |> Transport.map(&(&1 |> Map.put(:plans, &1.data) |> Map.delete(:data)))
  end
end

defmodule Prawnwire.Lists do
  @moduledoc """
  The newsletter lists of the organization.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc "The lists: `{:ok, [%{id:, name:, double_opt_in:, member_count:, created_at:}]}`."
  @spec list(Client.t()) :: Prawnwire.result([map()])
  def list(%Client{} = client), do: client |> Transport.fetch("/lists") |> Transport.map(& &1.data)

  @doc """
  Create a list.

  Keys: `:name`, `:double_opt_in`, `:newsletter_domain_id`, `:from_label`, `:from_name`, `:reply_to`, `:auto_bcc`. Required: `:name`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params) do
    p =
      Wire.params!(params, [:name, :double_opt_in, :newsletter_domain_id, :from_label, :from_name, :reply_to, :auto_bcc])

    Wire.require!(p, [:name])

    body =
      Wire.pick(p, [
        {"name", :name},
        {"double_opt_in", :double_opt_in},
        {"newsletter_domain_id", :newsletter_domain_id},
        {"from_label", :from_label},
        {"from_name", :from_name},
        {"reply_to", :reply_to},
        {"auto_bcc", :auto_bcc}
      ])

    client |> Transport.submit(:post, "/lists", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  A list with its settings.
  """
  @spec get(Client.t(), String.t()) :: Prawnwire.result(term())
  def get(%Client{} = client, list_id) do
    client |> Transport.fetch("/lists/#{Wire.encode(list_id)}") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Change a list.

  Keys: `:name`, `:double_opt_in`, `:newsletter_domain_id`, `:from_label`, `:from_name`, `:reply_to`, `:auto_bcc`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec update(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def update(%Client{} = client, list_id, params \\ %{}) do
    p =
      Wire.params!(params, [:name, :double_opt_in, :newsletter_domain_id, :from_label, :from_name, :reply_to, :auto_bcc])

    body =
      Wire.pick(p, [
        {"name", :name},
        {"double_opt_in", :double_opt_in},
        {"newsletter_domain_id", :newsletter_domain_id},
        {"from_label", :from_label},
        {"from_name", :from_name},
        {"reply_to", :reply_to},
        {"auto_bcc", :auto_bcc}
      ])

    client |> Transport.submit(:patch, "/lists/#{Wire.encode(list_id)}", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Delete a list; its contacts stay.
  """
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(term())
  def delete(%Client{} = client, list_id) do
    client |> Transport.submit(:delete, "/lists/#{Wire.encode(list_id)}") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Give a list its own footer, or null for the default.

  Keys: `:footer_id`. Required: `:footer_id`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec set_footer(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def set_footer(%Client{} = client, list_id, params) do
    p = Wire.params!(params, [:footer_id])
    Wire.require!(p, [:footer_id])
    body = Wire.pick(p, [{"footer_id", :footer_id}])
    client |> Transport.submit(:put, "/lists/#{Wire.encode(list_id)}/footer", body) |> Transport.map(&Wire.data/1)
  end
end

defmodule Prawnwire.Fields do
  @moduledoc """
  The custom contact fields of the organization.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc "The fields: `{:ok, [%{key:, label:, type:}]}`."
  @spec list(Client.t()) :: Prawnwire.result([map()])
  def list(%Client{} = client), do: client |> Transport.fetch("/fields") |> Transport.map(& &1.data)

  @doc """
  Create a contact field.

  Keys: `:key`, `:label`, `:type`. Required: `:key`, `:label`, `:type`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params) do
    p = Wire.params!(params, [:key, :label, :type])
    Wire.require!(p, [:key, :label, :type])
    body = Wire.pick(p, [{"key", :key}, {"label", :label}, {"type", :type}])
    client |> Transport.submit(:post, "/fields", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Delete a contact field.
  """
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(term())
  def delete(%Client{} = client, key) do
    client |> Transport.submit(:delete, "/fields/#{Wire.encode(key)}") |> Transport.map(&Wire.data/1)
  end
end

defmodule Prawnwire.Tags do
  @moduledoc """
  The tags in use on contacts, with their counts.
  """

  alias Prawnwire.{Client, Transport}

  @doc "The tags: `{:ok, [%{tag:, count:}]}`."
  @spec list(Client.t()) :: Prawnwire.result([map()])
  def list(%Client{} = client), do: client |> Transport.fetch("/tags") |> Transport.map(& &1.data)
end
