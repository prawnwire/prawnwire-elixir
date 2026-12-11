defmodule Prawnwire.Emails do
  @moduledoc """
  Sending email, and reading message activity.
  """

  import Kernel, except: [send: 2]

  alias Prawnwire.{Client, Transport, Wire}

  @message_keys [
    :from,
    :to,
    :cc,
    :bcc,
    :reply_to,
    :subject,
    :html,
    :text,
    :headers,
    :tag,
    :metadata,
    :attachments,
    :track_opens,
    :message_stream
  ]

  @doc """
  Sends one message. Returns when the API has accepted it for delivery.

  The message is a map or keyword list with these keys:

    * `:from` - the sender, such as `"Ada <ada@example.com>"`, on a verified domain.
    * `:to`, `:cc`, `:bcc`, `:reply_to` - a string or a list of strings. Several addresses are sent comma separated,
      so put a display name that contains a comma in quotes: `~s("Doe, Jane" <jane@example.org>)`.
    * `:subject`, `:text`, `:html` - a message needs `:text`, `:html` or both.
    * `:headers` - a map of name to value (sent in key order), or a list of `{name, value}` tuples or
      `%{name: name, value: value}` maps that keeps its order.
    * `:tag`, `:metadata` - a tag, and a map of your own string keys to string values.
    * `:attachments` - a list of maps with `:filename`, `:content_type`, `:content_id` (for inline images) and
      either `:content`, a base64 string, or `:data`, the raw bytes.
    * `:track_opens` - a boolean.
    * `:message_stream` - `"broadcast"` sends to a newsletter audience.

  Returns `{:ok, %{to:, submitted_at:, message_id:, error_code: 0, message:}}`. A refused message is
  `{:error, %Prawnwire.Error{status: 422, code: code}}` where `code` is the email style error code (`400`, `405`,
  `406`, ...).

  ## Example

      Prawnwire.Emails.send(client, %{
        from: "Ada <ada@example.com>",
        to: ["grace@example.org", "linus@example.org"],
        subject: "Welcome",
        text: "Hi, welcome aboard.",
        tag: "welcome",
        metadata: %{"plan" => "pro"},
        attachments: [%{filename: "guide.pdf", content_type: "application/pdf", data: File.read!("guide.pdf")}]
      })
  """
  @spec send(Client.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def send(%Client{} = client, message), do: Transport.submit(client, :post, "/email", message_body(message))

  @doc """
  Sends up to 500 messages (maps with the keys of `send/2`) in one request.

  Returns one result per message, in order: `%{ok: true, to:, submitted_at:, message_id:, error_code: 0, message:}`,
  or, for a message the API refused, `%{ok: false, error_code:, message:}`. It returns an error only when the whole
  request fails.
  """
  @spec send_batch(Client.t(), [Prawnwire.params()]) :: Prawnwire.result([map()])
  def send_batch(%Client{} = client, messages) do
    client
    |> Transport.request(:post, "/email/batch", body: Enum.map(messages, &message_body/1))
    |> Transport.map(fn answers ->
      Enum.map(answers, fn answer ->
        result = Wire.from_wire(answer)

        if result[:error_code] == 0,
          do: Map.put(result, :ok, true),
          else: %{ok: false, error_code: result[:error_code], message: result[:message]}
      end)
    end)
  end

  @doc """
  A page of sent and queued messages, newest first: `{:ok, %{total_count:, messages: [...]}}`. Needs `email:read`.

  Options: `:count`, `:offset`, `:status`, `:recipient`, `:from_email`, `:tag`, `:subject`, `:from_date`,
  `:to_date` (a `DateTime` or an ISO 8601 string) and `:message_stream`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result(map())
  def list(%Client{} = client, opts \\ []) do
    p =
      Wire.params!(opts, [
        :count,
        :offset,
        :status,
        :recipient,
        :from_email,
        :tag,
        :subject,
        :from_date,
        :to_date,
        :message_stream
      ])

    Transport.fetch(client, "/messages/outbound",
      count: p[:count],
      offset: p[:offset],
      status: p[:status],
      recipient: p[:recipient],
      fromemail: p[:from_email],
      tag: p[:tag],
      subject: p[:subject],
      fromdate: p[:from_date],
      todate: p[:to_date],
      messagestream: p[:message_stream]
    )
  end

  @doc """
  One message with its bodies and delivery `:events`. Needs `email:read`.

  Each event is `%{recipient:, type:, received_at:, details:}`. A message that does not exist is
  `{:error, %Prawnwire.Error{status: 422, code: 701}}`.
  """
  @spec get(Client.t(), String.t()) :: Prawnwire.result(map())
  def get(%Client{} = client, id) do
    client
    |> Transport.request(:get, "/messages/outbound/#{Wire.encode(id)}/details")
    |> Transport.map(fn answer ->
      events =
        for event <- List.wrap(answer["MessageEvents"]) do
          %{
            recipient: event["Recipient"],
            type: event["Type"],
            received_at: event["ReceivedAt"],
            details: get_in(event, ["Details", "Summary"])
          }
        end

      answer |> Map.delete("MessageEvents") |> Wire.from_wire() |> Map.put(:events, events)
    end)
  end

  defp message_body(message) do
    p = Wire.params!(message, @message_keys)

    Wire.compact(%{
      "From" => p[:from],
      "To" => Wire.addresses(p[:to]),
      "Cc" => Wire.addresses(p[:cc]),
      "Bcc" => Wire.addresses(p[:bcc]),
      "ReplyTo" => Wire.addresses(p[:reply_to]),
      "Subject" => p[:subject],
      "HtmlBody" => p[:html],
      "TextBody" => p[:text],
      "Headers" => p[:headers] && header_list(p[:headers]),
      "Tag" => p[:tag],
      "Metadata" => p[:metadata],
      "Attachments" => p[:attachments] && Enum.map(p[:attachments], &attachment_body/1),
      "TrackOpens" => p[:track_opens],
      "MessageStream" => p[:message_stream]
    })
  end

  defp header_list(headers) do
    Enum.map(headers, fn
      %{name: name, value: value} -> %{"Name" => to_string(name), "Value" => value}
      {name, value} -> %{"Name" => to_string(name), "Value" => value}
    end)
  end

  defp attachment_body(attachment) do
    a = Wire.params!(attachment, [:filename, :content, :data, :content_type, :content_id])

    Wire.compact(%{
      "Name" => a[:filename],
      "Content" => a[:content] || (a[:data] && Base.encode64(a[:data])),
      "ContentType" => a[:content_type],
      "ContentID" => a[:content_id]
    })
  end
end
