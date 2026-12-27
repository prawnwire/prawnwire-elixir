defmodule Prawnwire.Neutral do
  @moduledoc """
  Maps the neutral names, inputs and results of the conformance suite to the Elixir SDK and back.
  """

  alias Prawnwire.{
    AgentMailboxes,
    AgentWebhooks,
    Contacts,
    Domains,
    Emails,
    Fields,
    Hooks,
    Lists,
    Members,
    Plans,
    Suppressions,
    Tags
  }

  alias Prawnwire.AgentMailboxes.{Messages, Threads}

  # Properties holding the caller's own keys: never renamed.
  @raw_keys ~w(metadata fields properties templateModel testRenderModel suggestedTemplateModel blocks trigger config scope
               criteria rule style listBlocks allBlocks goal lanes steps lists event email)
  @batch_keys ~w(contacts events messages)

  defp table,
    do: %{
      "me" => &Prawnwire.me(&1),
      "domains.list" => &Domains.list(&1),
      "members.list" => &Members.list(&1),
      "plans.list" => &Plans.list(&1),
      "emails.send" => &Emails.send(&1, &2),
      "emails.sendBatch" => &Emails.send_batch(&1, &2.messages),
      "emails.list" => &Emails.list(&1, &2),
      "emails.get" => &Emails.get(&1, &2.id),
      "suppressions.list" => &Suppressions.list(&1, &2),
      "suppressions.create" => &Suppressions.create(&1, &2.addresses),
      "suppressions.delete" => &Suppressions.delete(&1, &2.addresses),
      "contacts.upsert" => &Contacts.upsert(&1, &2),
      "contacts.list" => &Contacts.list(&1, &2),
      "contacts.recent" => &Contacts.recent(&1, &2),
      "contacts.get" => &Contacts.get(&1, &2.contact_id),
      "contacts.addTag" => &add_tag/2,
      "contacts.removeTag" => &remove_tag/2,
      "emails.sendWithTemplate" => &Emails.send_with_template(&1, &2),
      "emails.sendBatchWithTemplates" => &Emails.send_batch_with_templates(&1, &2.messages),
      "lists.list" => &Lists.list(&1),
      "fields.list" => &Fields.list(&1),
      "tags.list" => &Tags.list(&1),
      "hooks.create" => &Hooks.create(&1, &2),
      "hooks.delete" => &Hooks.delete(&1, &2.hook_id),
      "agentMailboxes.create" => &AgentMailboxes.create(&1, &2),
      "agentMailboxes.list" => &AgentMailboxes.list(&1, &2),
      "agentMailboxes.get" => &AgentMailboxes.get(&1, &2.address),
      "agentMailboxes.delete" => &AgentMailboxes.delete(&1, &2.address),
      "agentMailboxes.update" => &AgentMailboxes.update(&1, &2.address, &2.changes),
      "agentMailboxes.createKey" => &AgentMailboxes.create_key(&1, &2.address, Map.get(&2, :options, %{})),
      "agentMailboxes.getPolicy" => &AgentMailboxes.get_policy(&1, &2.address),
      "agentMailboxes.updatePolicy" => &AgentMailboxes.update_policy(&1, &2.address, &2.changes),
      "agentMailboxes.replaceRules" => &AgentMailboxes.replace_rules(&1, &2.address, &2.rules),
      "agentMailboxes.messages.list" => &Messages.list(&1, &2.address, Map.delete(&2, :address)),
      "agentMailboxes.messages.get" => &Messages.get(&1, &2.address, &2.id),
      "agentMailboxes.messages.send" => &Messages.send(&1, &2.address, Map.delete(&2, :address)),
      "agentMailboxes.messages.downloadAttachment" =>
        &Messages.download_attachment(&1, &2.address, &2.id, &2.attachment_id),
      "agentMailboxes.messages.move" => &Messages.move(&1, &2.address, &2.id, &2.folder),
      "agentMailboxes.messages.setLabels" => &Messages.set_labels(&1, &2.address, &2.id, &2.changes),
      "agentMailboxes.threads.list" => &Threads.list(&1, &2.address, Map.delete(&2, :address)),
      "agentMailboxes.threads.get" => &Threads.get(&1, &2.address, &2.thread_id),
      "agentWebhooks.create" => &AgentWebhooks.create(&1, &2),
      "agentWebhooks.list" => &AgentWebhooks.list(&1),
      "agentWebhooks.get" => &AgentWebhooks.get(&1, &2.id),
      "agentWebhooks.delete" => &AgentWebhooks.delete(&1, &2.id),
      "agentWebhooks.deliveries" => &AgentWebhooks.deliveries(&1, &2.id, Map.delete(&2, :id)),
      "agentWebhooks.test" => &AgentWebhooks.test(&1, &2.id),
      "agentWebhooks.resend" => &AgentWebhooks.resend(&1, &2.id, &2.delivery_id)
    }

  @doc "The neutral operation names the harness can call."
  @spec operations() :: [String.t()]
  def operations, do: Map.keys(table()) ++ Prawnwire.Neutral.Generic.operations()

  @doc "Calls the operation with a client and the neutral input of a case. Returns the SDK's own `{:ok, _} | {:error, _}`."
  @spec call(String.t(), Prawnwire.Client.t(), map()) :: Prawnwire.result(term())
  def call(operation, client, input) do
    case Prawnwire.Neutral.Generic.lookup(operation) do
      nil -> call_table(operation, client, input)
      generic -> call_generic(generic, client, input)
    end
  end

  # The Templates and Newsletters operations share one shape (conformance README 2.1): path parameters first, then the
  # rest as one params map, or as one array for a batch.
  defp call_generic({module, function, path_keys}, client, input) do
    ids = Enum.map(path_keys, &Map.fetch!(input, &1))
    rest = input(Map.drop(input, path_keys))

    arguments =
      case Map.to_list(rest) do
        [] -> []
        [{key, items}] -> if Atom.to_string(key) in @batch_keys, do: [items], else: [rest]
        _ -> [rest]
      end

    apply(module, function, [client | ids] ++ arguments)
  end

  defp add_tag(client, %{user_id: user_id, tag: tag}), do: Contacts.add_tag_by_user_id(client, user_id, tag)
  defp add_tag(client, %{email: email, tag: tag}), do: Contacts.add_tag(client, email, tag)
  defp remove_tag(client, %{user_id: user_id, tag: tag}), do: Contacts.remove_tag_by_user_id(client, user_id, tag)
  defp remove_tag(client, %{email: email, tag: tag}), do: Contacts.remove_tag(client, email, tag)

  defp call_table(operation, client, input) do
    function = Map.fetch!(table(), operation)
    if Function.info(function, :arity) == {:arity, 1}, do: function.(client), else: function.(client, input(input))
  end

  @doc "The neutral lowerCamelCase input as Elixir params: snake case atom keys, except in user data."
  @spec input(term(), String.t() | nil) :: term()
  def input(value, key \\ nil)

  def input(%{"$bytesBase64" => base64}, _key), do: Base.decode64!(base64)
  def input(%{"$datetime" => iso}, _key), do: elem(DateTime.from_iso8601(iso), 1)

  def input(value, key)
      when is_map(value) and (key in @raw_keys or (key == "headers" and not is_map_key(value, "name"))),
      do: value

  def input(value, "attachments") when is_map(value), do: value |> attachment() |> convert()
  def input(value, _key) when is_map(value), do: convert(value)
  def input(value, key) when is_list(value), do: Enum.map(value, &input(&1, key))
  def input(value, _key), do: value

  defp convert(map), do: Map.new(map, fn {name, item} -> {snake(name), input(item, name)} end)

  # Raw bytes go in `data`; a string is base64 and goes in `content`.
  defp attachment(%{"content" => %{"$bytesBase64" => _}} = value) do
    {content, rest} = Map.pop!(value, "content")
    Map.put(rest, "data", content)
  end

  defp attachment(value), do: value

  defp snake(name), do: name |> String.replace(~r/[A-Z]/, &"_#{String.downcase(&1)}") |> String.to_atom()

  @doc "An SDK result as the neutral lowerCamelCase JSON value."
  @spec result(term()) :: term()
  def result(value) when is_map(value) and not is_struct(value) do
    Map.new(value, fn {name, item} -> {if(is_atom(name), do: camel(name), else: name), result(item)} end)
  end

  def result(value) when is_list(value), do: Enum.map(value, &result/1)
  def result(value), do: value

  defp camel(name),
    do: name |> to_string() |> String.replace(~r/_([a-z\d])/, fn <<"_", letter>> -> String.upcase(<<letter>>) end)

  @doc "The neutral result of a download: the bytes as base64."
  @spec download(map()) :: map()
  def download(%{content: content, content_type: content_type, filename: filename}) do
    %{"contentBase64" => Base.encode64(content), "contentType" => content_type, "filename" => filename}
  end
end
