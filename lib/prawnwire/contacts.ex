defmodule Prawnwire.Contacts do
  @moduledoc """
  Newsletter contacts.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  Adds a contact, or updates the one with this `:email`.

  Returns `{:ok, %{created: boolean, contact: contact}}`. A new contact needs a `:consent_statement`. Pass
  `name: nil` to clear the name; leave `:name` out to keep it. The keys of `:fields` are yours and are sent as they
  are. Other keys: `:tags` and `:lists` (lists of strings).
  """
  @spec upsert(Client.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def upsert(%Client{} = client, params) do
    p = Wire.params!(params, [:email, :name, :fields, :tags, :lists, :consent_statement])

    body =
      Wire.compact(%{
        "email" => p[:email],
        "fields" => p[:fields],
        "tags" => p[:tags],
        "lists" => p[:lists],
        "consent_statement" => p[:consent_statement]
      })

    body = if Map.has_key?(p, :name), do: Map.put(body, "name", p.name), else: body

    client
    |> Transport.submit(:post, "/contacts", body)
    |> Transport.map(&%{created: &1.created, contact: &1.data})
  end

  @doc """
  A page of contacts: `{:ok, %{contacts: [...], total: integer | nil}}`. A lookup by `:email` has a `:total` of `nil`.

  Options: `:email`, `:limit`, `:offset`, `:status` and `:tag`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def list(%Client{} = client, opts \\ []) do
    p = Wire.params!(opts, [:email, :limit, :offset, :status, :tag])

    client
    |> Transport.fetch("/contacts",
      email: p[:email],
      limit: p[:limit],
      offset: p[:offset],
      status: p[:status],
      tag: p[:tag]
    )
    |> Transport.map(&%{contacts: &1.data, total: Map.get(&1, :total)})
  end

  @doc """
  Recent contacts for one `:event` (`"subscribed"`, `"unsubscribed"`, ...). Options: `:event` and `:limit`.
  """
  @spec recent(Client.t(), Prawnwire.params()) :: Prawnwire.result([map()])
  def recent(%Client{} = client, opts) do
    p = Wire.params!(opts, [:event, :limit])
    client |> Transport.fetch("/contacts/recent", event: p[:event], limit: p[:limit]) |> Transport.map(& &1.data)
  end

  @doc "One contact by id."
  @spec get(Client.t(), String.t()) :: Prawnwire.result(map())
  def get(%Client{} = client, contact_id) do
    client |> Transport.fetch("/contacts/#{Wire.encode(contact_id)}") |> Transport.map(& &1.data)
  end

  @doc "Adds a tag to the contact with this email. Returns the contact."
  @spec add_tag(Client.t(), String.t(), String.t()) :: Prawnwire.result(map())
  def add_tag(%Client{} = client, email, tag) do
    client
    |> Transport.submit(:post, "/contacts/tags", %{"email" => email, "tag" => tag})
    |> Transport.map(& &1.data)
  end

  @doc "Removes a tag from the contact with this email. Returns the contact."
  @spec remove_tag(Client.t(), String.t(), String.t()) :: Prawnwire.result(map())
  def remove_tag(%Client{} = client, email, tag) do
    client
    |> Transport.submit(:post, "/contacts/tags/remove", %{"email" => email, "tag" => tag})
    |> Transport.map(& &1.data)
  end
end

defmodule Prawnwire.Hooks do
  @moduledoc """
  Webhook hooks for newsletter events. The webhooks of agent mailboxes are `Prawnwire.AgentWebhooks`.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  Creates a hook for `:event`, delivered to `:target_url`.

  Returns `{:ok, %{id:, event:, target_url:, created_at:, secret:}}`. The secret is in this answer only; check a
  delivery with `Prawnwire.Webhooks.verify_signature/4`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def create(%Client{} = client, params) do
    p = Wire.params!(params, [:event, :target_url])

    client
    |> Transport.submit(:post, "/hooks", %{"event" => p[:event], "target_url" => p[:target_url]})
    |> Transport.map(& &1.data)
  end

  @doc "Deletes a hook. Returns `{:ok, nil}`."
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(nil)
  def delete(%Client{} = client, hook_id) do
    client |> Transport.request(:delete, "/hooks/#{Wire.encode(hook_id)}") |> Transport.map(fn _answer -> nil end)
  end
end
