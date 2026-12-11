defmodule Prawnwire.AgentMailboxes do
  @moduledoc """
  Mailboxes your software creates for AI agents and test runners.

  Every call needs a key with the `agent_mailboxes` scope, or `agent_mailboxes:all` to use mailboxes other keys
  created. The messages and threads of a mailbox are in `Prawnwire.AgentMailboxes.Messages` and
  `Prawnwire.AgentMailboxes.Threads`.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  Creates a kept (`kind: "kept"`) or throwaway mailbox.

  Params: `:local_part`, `:domain`, `:name`, `:kind`, `:expires_in` (seconds, throwaway mailboxes) and
  `:mailbox_key`, a map with `:access`, `:days` and `:name` (any may be left out).

  The mailbox has `status: "ready"`, or `"creating"` when that takes long: use `get/2` until it is ready. With
  `:mailbox_key` the answer carries `mailbox_key: %{id:, key:, access:, expires_at:}`, or `mailbox_key: nil` when the
  key could not be made. Without it, the answer has no `:mailbox_key` key.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def create(%Client{} = client, params) do
    p = Wire.params!(params, [:local_part, :domain, :name, :kind, :expires_in, :mailbox_key])

    body =
      Wire.compact(%{
        "local_part" => p[:local_part],
        "domain" => p[:domain],
        "name" => p[:name],
        "kind" => p[:kind],
        "expires_in" => p[:expires_in],
        "mailbox_key" => p[:mailbox_key] && Wire.compact(Map.new(p[:mailbox_key]))
      })

    Transport.submit(client, :post, "/agent-mailboxes", body)
  end

  @doc """
  The mailboxes the key may use, newest first: `{:ok, %{mailboxes: [...], next_cursor: String.t() | nil}}`.

  Options: `:limit` and `:cursor`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def list(%Client{} = client, opts \\ []) do
    p = Wire.params!(opts, [:limit, :cursor])

    client
    |> Transport.fetch("/agent-mailboxes", limit: p[:limit], cursor: p[:cursor])
    |> Transport.map(&%{mailboxes: &1.data, next_cursor: Map.get(&1, :next_cursor)})
  end

  @doc """
  One mailbox: `{:ok, %{address:, name:, kind:, status:, paused:, expires_at:, created_at:}}`.
  """
  @spec get(Client.t(), String.t()) :: Prawnwire.result(map())
  def get(%Client{} = client, address), do: Transport.fetch(client, path(address))

  @doc """
  Renames a mailbox, or gives a throwaway mailbox a new expiry counted from now. Params: `:name` and `:expires_in`
  (seconds).
  """
  @spec update(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def update(%Client{} = client, address, changes) do
    p = Wire.params!(changes, [:name, :expires_in])
    Transport.submit(client, :patch, path(address), Wire.compact(%{"name" => p[:name], "expires_in" => p[:expires_in]}))
  end

  @doc "Queues the deletion of a mailbox and its mail. Returns the mailbox with `status: \"deleting\"`."
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(map())
  def delete(%Client{} = client, address), do: Transport.submit(client, :delete, path(address))

  @doc """
  Makes a `pwmk_` key that opens only this mailbox: `{:ok, %{id:, key:, access:, expires_at:}}`. The key is shown
  once. Options: `:access`, `:days` and `:name`.
  """
  @spec create_key(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def create_key(%Client{} = client, address, opts \\ []) do
    p = Wire.params!(opts, [:access, :days, :name])
    body = Wire.compact(%{"access" => p[:access], "days" => p[:days], "name" => p[:name]})
    Transport.submit(client, :post, "#{path(address)}/keys", body)
  end

  @doc """
  The caps, the pause switch and the allow and block lists: `{:ok, %{can_send:, paused:, send_daily_cap:,
  sent_today:, thread_reply_cap:, reply_to_automated:, rules: %{inbound: %{allow:, block:}, outbound: ...}}}`.
  """
  @spec get_policy(Client.t(), String.t()) :: Prawnwire.result(map())
  def get_policy(%Client{} = client, address), do: Transport.fetch(client, "#{path(address)}/policy")

  @doc """
  Changes the caps, the loop guard setting or the pause switch. What you leave out stays as it is. Params:
  `:send_daily_cap`, `:thread_reply_cap`, `:reply_to_automated` and `:paused`.
  """
  @spec update_policy(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def update_policy(%Client{} = client, address, changes) do
    p = Wire.params!(changes, [:send_daily_cap, :thread_reply_cap, :reply_to_automated, :paused])

    body =
      Wire.compact(%{
        "send_daily_cap" => p[:send_daily_cap],
        "thread_reply_cap" => p[:thread_reply_cap],
        "reply_to_automated" => p[:reply_to_automated],
        "paused" => p[:paused]
      })

    Transport.submit(client, :patch, "#{path(address)}/policy", body)
  end

  @doc """
  Replaces the allow and block lists you pass. Params: `:inbound` and `:outbound`, each `%{allow: [...], block: [...]}`.
  A list you leave out is kept; an empty list clears it. Returns the policy.
  """
  @spec replace_rules(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def replace_rules(%Client{} = client, address, rules) do
    p = Wire.params!(rules, [:inbound, :outbound])
    body = Wire.compact(%{"inbound" => p[:inbound], "outbound" => p[:outbound]})
    Transport.submit(client, :put, "#{path(address)}/rules", body)
  end

  @doc false
  @spec path(String.t()) :: String.t()
  def path(address), do: "/agent-mailboxes/#{Wire.encode(address)}"
end

defmodule Prawnwire.AgentMailboxes.Messages do
  @moduledoc """
  Messages in an agent mailbox: read them, and send from it.
  """

  alias Prawnwire.{AgentMailboxes, Client, Transport, Wire}

  @doc """
  What arrived in the Inbox and Junk folders, newest arrival first: `{:ok, %{messages: [...], next_cursor:}}`.

  Options: `:since` (a `DateTime` or an ISO 8601 string), `:to`, `:from`, `:subject`, `:limit` and `:cursor`.
  """
  @spec list(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def list(%Client{} = client, address, opts \\ []) do
    p = Wire.params!(opts, [:since, :to, :from, :subject, :limit, :cursor])

    client
    |> Transport.fetch("#{AgentMailboxes.path(address)}/messages",
      since: p[:since],
      to: p[:to],
      from: p[:from],
      subject: p[:subject],
      limit: p[:limit],
      cursor: p[:cursor]
    )
    |> Transport.map(&%{messages: &1.data, next_cursor: Map.get(&1, :next_cursor)})
  end

  @doc """
  One message with its `:text`, `:html`, `:links` (`%{url:, text:}`) and `:attachments`
  (`%{id:, filename:, content_type:, size:}`).
  """
  @spec get(Client.t(), String.t(), String.t()) :: Prawnwire.result(map())
  def get(%Client{} = client, address, id),
    do: Transport.fetch(client, "#{AgentMailboxes.path(address)}/messages/#{Wire.encode(id)}")

  @doc """
  Sends from a kept mailbox, or answers a message with `:reply_to_message_id` (the API's `reply_to`, which is not a
  Reply-To header).

  Params: `:to`, `:cc`, `:bcc` (a recipient or a list of them; a recipient is a string or `%{name:, address:}`),
  `:subject`, `:text`, `:html` and `:reply_to_message_id`. Returns `{:ok, %{message_id:, thread_key:, to:}}` once the
  mailbox has accepted the message, which is not delivered.

  A rule or a limit that refuses the send is an error whose `code` is `"daily_cap"`, `"thread_cap"`, `"allowance"`,
  `"paused"`, `"receive_only"`, `"recipient_blocked"`, `"recipient_not_allowed"` or `"loop_guard"`.
  """
  @spec send(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def send(%Client{} = client, address, params) do
    p = Wire.params!(params, [:to, :cc, :bcc, :subject, :text, :html, :reply_to_message_id])

    body =
      Wire.compact(%{
        "to" => recipients(p[:to]),
        "cc" => recipients(p[:cc]),
        "bcc" => recipients(p[:bcc]),
        "subject" => p[:subject],
        "text" => p[:text],
        "html" => p[:html],
        "reply_to" => p[:reply_to_message_id]
      })

    Transport.submit(client, :post, "#{AgentMailboxes.path(address)}/messages", body)
  end

  @doc """
  An attachment's bytes: `{:ok, %{content: binary, content_type: String.t() | nil, filename: String.t() | nil}}`.
  The type and the name are `nil` when the mailbox sent none. Sizes over 25 MB are refused.
  """
  @spec download_attachment(Client.t(), String.t(), String.t(), String.t()) :: Prawnwire.result(map())
  def download_attachment(%Client{} = client, address, id, attachment_id) do
    Transport.download(
      client,
      "#{AgentMailboxes.path(address)}/messages/#{Wire.encode(id)}/attachments/#{Wire.encode(attachment_id)}"
    )
  end

  @doc """
  Moves a message to `"inbox"`, `"archive"`, `"trash"` or `"junk"`. Returns `{:ok, %{id:, folder:}}` with the new id.
  """
  @spec move(Client.t(), String.t(), String.t(), String.t()) :: Prawnwire.result(map())
  def move(%Client{} = client, address, id, folder) do
    Transport.submit(client, :post, "#{AgentMailboxes.path(address)}/messages/#{Wire.encode(id)}/move", %{
      "folder" => folder
    })
  end

  @doc """
  Adds and removes labels in one call. Params: `:add` and `:remove`, lists of labels. Returns `{:ok, %{id:,
  labels:}}` with all of the message's labels.
  """
  @spec set_labels(Client.t(), String.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def set_labels(%Client{} = client, address, id, changes) do
    p = Wire.params!(changes, [:add, :remove])
    body = Wire.compact(%{"add" => p[:add], "remove" => p[:remove]})
    Transport.submit(client, :post, "#{AgentMailboxes.path(address)}/messages/#{Wire.encode(id)}/labels", body)
  end

  defp recipients(nil), do: nil

  defp recipients(value) do
    for recipient <- List.wrap(value) do
      case recipient do
        %{} = map -> %{"name" => map[:name], "address" => map[:address]}
        address -> address
      end
    end
  end
end

defmodule Prawnwire.AgentMailboxes.Threads do
  @moduledoc """
  Conversations in an agent mailbox, sent mail included.
  """

  alias Prawnwire.{AgentMailboxes, Client, Transport, Wire}

  @doc """
  Threads, newest activity first: `{:ok, %{threads: [...], next_cursor:}}`. Options: `:limit` and `:cursor`.
  """
  @spec list(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def list(%Client{} = client, address, opts \\ []) do
    p = Wire.params!(opts, [:limit, :cursor])

    client
    |> Transport.fetch("#{AgentMailboxes.path(address)}/threads", limit: p[:limit], cursor: p[:cursor])
    |> Transport.map(&%{threads: &1.data, next_cursor: Map.get(&1, :next_cursor)})
  end

  @doc "One thread with its `:messages`, oldest first."
  @spec get(Client.t(), String.t(), String.t()) :: Prawnwire.result(map())
  def get(%Client{} = client, address, thread_id),
    do: Transport.fetch(client, "#{AgentMailboxes.path(address)}/threads/#{Wire.encode(thread_id)}")
end

defmodule Prawnwire.AgentWebhooks do
  @moduledoc """
  Webhook endpoints that hear about agent mailbox events. Needs the `agent_mailboxes` scope.

  Check what an endpoint receives with `Prawnwire.Webhooks.verify_signature/4`.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  Adds an endpoint. Params: `:url`, `:events` (a list of event names) and `:description`.

  The `:secret` that signs its deliveries is in this answer only.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def create(%Client{} = client, params) do
    p = Wire.params!(params, [:url, :events, :description])
    body = Wire.compact(%{"url" => p[:url], "events" => p[:events], "description" => p[:description]})
    Transport.submit(client, :post, "/agent-webhooks", body)
  end

  @doc "The endpoints this key may see."
  @spec list(Client.t()) :: Prawnwire.result([map()])
  def list(%Client{} = client), do: client |> Transport.fetch("/agent-webhooks") |> Transport.map(& &1.data)

  @doc "One endpoint: `{:ok, %{id:, url:, description:, events:, mailboxes:, enabled:, disabled_reason:, secret_hint:, created_at:}}`."
  @spec get(Client.t(), String.t()) :: Prawnwire.result(map())
  def get(%Client{} = client, id), do: Transport.fetch(client, "/agent-webhooks/#{Wire.encode(id)}")

  @doc "Deletes an endpoint with its delivery log. Returns `{:ok, nil}`."
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(nil)
  def delete(%Client{} = client, id) do
    client
    |> Transport.request(:delete, "/agent-webhooks/#{Wire.encode(id)}")
    |> Transport.map(fn _answer -> nil end)
  end

  @doc "An endpoint's deliveries, newest first: `{:ok, %{deliveries: [...], total:}}`. Options: `:limit` and `:offset`."
  @spec deliveries(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def deliveries(%Client{} = client, id, opts \\ []) do
    p = Wire.params!(opts, [:limit, :offset])

    client
    |> Transport.fetch("/agent-webhooks/#{Wire.encode(id)}/deliveries", limit: p[:limit], offset: p[:offset])
    |> Transport.map(&%{deliveries: &1.data, total: &1.total})
  end

  @doc "Queues a `webhook.test` delivery and returns it."
  @spec test(Client.t(), String.t()) :: Prawnwire.result(map())
  def test(%Client{} = client, id), do: Transport.submit(client, :post, "/agent-webhooks/#{Wire.encode(id)}/test")

  @doc "Queues a delivery of the same event again and returns the new delivery."
  @spec resend(Client.t(), String.t(), String.t()) :: Prawnwire.result(map())
  def resend(%Client{} = client, id, delivery_id) do
    Transport.submit(client, :post, "/agent-webhooks/#{Wire.encode(id)}/deliveries/#{Wire.encode(delivery_id)}/resend")
  end
end
