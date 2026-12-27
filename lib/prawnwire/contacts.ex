defmodule Prawnwire.Contacts do
  @moduledoc """
  Newsletter contacts.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  Adds a contact, or updates the one with this `:email` or `:user_id` (your own id for the contact).

  Returns `{:ok, %{created: boolean, contact: contact}}`. A new contact needs an `:email` and a `:consent_statement`.
  Pass `name: nil` (or `language: nil`) to clear it; leave it out to keep it. `subscribed: false` keeps a new contact out
  of the audience, or unsubscribes an existing one. The keys of `:fields` are yours and are sent as they are. Other
  keys: `:tags` and `:lists` (lists of strings).
  """
  @spec upsert(Client.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def upsert(%Client{} = client, params) do
    p =
      Wire.params!(params, [:email, :user_id, :name, :language, :subscribed, :fields, :tags, :lists, :consent_statement])

    body =
      Wire.compact(%{
        "email" => p[:email],
        "user_id" => p[:user_id],
        "subscribed" => p[:subscribed],
        "fields" => p[:fields],
        "tags" => p[:tags],
        "lists" => p[:lists],
        "consent_statement" => p[:consent_statement]
      })

    body = Map.merge(body, Wire.pick(p, [{"name", :name}, {"language", :language}]))

    client
    |> Transport.submit(:post, "/contacts", body)
    |> Transport.map(&%{created: &1.created, contact: &1.data})
  end

  @doc """
  A page of contacts: `{:ok, %{contacts: [...], total: integer | nil}}`. A lookup by `:email` has a `:total` of `nil`.

  Options: `:email`, `:user_id`, `:limit`, `:offset`, `:status` and `:tag`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def list(%Client{} = client, opts \\ []) do
    p = Wire.params!(opts, [:email, :user_id, :limit, :offset, :status, :tag])

    client
    |> Transport.fetch("/contacts",
      email: p[:email],
      user_id: p[:user_id],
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

  @doc "Adds a tag to the contact with this `user_id`. Returns the contact."
  @spec add_tag_by_user_id(Client.t(), String.t(), String.t()) :: Prawnwire.result(map())
  def add_tag_by_user_id(%Client{} = client, user_id, tag) do
    client
    |> Transport.submit(:post, "/contacts/tags", %{"user_id" => user_id, "tag" => tag})
    |> Transport.map(& &1.data)
  end

  @doc "Removes a tag from the contact with this `user_id`. Returns the contact."
  @spec remove_tag_by_user_id(Client.t(), String.t(), String.t()) :: Prawnwire.result(map())
  def remove_tag_by_user_id(%Client{} = client, user_id, tag) do
    client
    |> Transport.submit(:post, "/contacts/tags/remove", %{"user_id" => user_id, "tag" => tag})
    |> Transport.map(& &1.data)
  end

  @doc "Removes a tag from the contact with this email. Returns the contact."
  @spec remove_tag(Client.t(), String.t(), String.t()) :: Prawnwire.result(map())
  def remove_tag(%Client{} = client, email, tag) do
    client
    |> Transport.submit(:post, "/contacts/tags/remove", %{"email" => email, "tag" => tag})
    |> Transport.map(& &1.data)
  end

  @doc """
  Create or update up to 1,000 contacts.
  """
  @spec batch(Client.t(), [map()]) :: Prawnwire.result(term())
  def batch(%Client{} = client, contacts) do
    client |> Transport.submit(:post, "/contacts/batch", %{"contacts" => contacts}) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Delete a contact.

  Keys: `:email`, `:user_id`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec delete(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def delete(%Client{} = client, params \\ %{}) do
    p = Wire.params!(params, [:email, :user_id])
    body = Wire.pick(p, [{"email", :email}, {"user_id", :user_id}])
    client |> Transport.submit(:post, "/contacts/delete", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Whether a contact is kept from newsletter mail, and why.

  Options: `:email`, `:user_id`.
  """
  @spec suppression(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def suppression(%Client{} = client, params \\ %{}) do
    p = Wire.params!(params, [:email, :user_id])

    client
    |> Transport.fetch("/contacts/suppression", [{"email", p[:email]}, {"user_id", p[:user_id]}])
    |> Transport.map(&Wire.data/1)
  end

  @doc """
  Subscribe a bounced contact again.

  Keys: `:email`, `:user_id`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec suppression_remove(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def suppression_remove(%Client{} = client, params \\ %{}) do
    p = Wire.params!(params, [:email, :user_id])
    body = Wire.pick(p, [{"email", :email}, {"user_id", :user_id}])
    client |> Transport.submit(:post, "/contacts/suppression/remove", body) |> Transport.map(&Wire.data/1)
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
