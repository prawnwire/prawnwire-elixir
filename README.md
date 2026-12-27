# prawnwire

The official Elixir client for the [Prawnwire](https://prawnwire.com) email send API. It uses
[Req](https://hex.pm/packages/req) and [Jason](https://hex.pm/packages/jason), covers every operation of the API,
verifies webhook signatures, and ships a [Swoosh](https://hex.pm/packages/swoosh) adapter. Elixir 1.15 and newer.

```elixir
def deps do
  [
    {:prawnwire, "~> 0.2.0"}
  ]
end
```

## Send an email

Create an API key in the Prawnwire console with the `email:send` scope. Send from an address on one of your verified
domains.

```elixir
client = Prawnwire.client(api_key: "pw_live_...")
# or set config :prawnwire, api_key: "..." (or the PRAWNWIRE_API_KEY environment variable) and call Prawnwire.client()

{:ok, sent} =
  Prawnwire.Emails.send(client, %{
    from: "Ada <ada@example.com>",
    to: "grace@example.org", # or ["grace@example.org", "linus@example.org"]
    subject: "Welcome",
    text: "Hi Grace, welcome aboard.",
    html: "<p>Hi Grace, welcome aboard.</p>",
    tag: "welcome",
    metadata: %{"plan" => "pro"},
    attachments: [%{filename: "guide.pdf", content_type: "application/pdf", data: File.read!("guide.pdf")}]
  })

sent.message_id   # "9d1f7c3a-..."
sent.submitted_at # "2026-12-10T09:30:00.123Z"
```

A message needs `:from`, at least one `:to`, and `:text`, `:html` or both. The other keys are `:cc`, `:bcc`,
`:reply_to`, `:subject`, `:headers` (a map, or a list of `{name, value}` tuples that keeps its order), `:tag`,
`:metadata`, `:attachments`, `:track_opens` and `:message_stream` (`"broadcast"` sends to a newsletter audience).
An attachment has `:filename`, `:content_type`, `:content_id` (for inline images) and either `:content`, a base64
string, or `:data`, the raw bytes. Several addresses are sent comma-separated, so put a display name that contains a
comma in quotes: `~s("Doe, Jane" <jane@example.org>)`.

Limits: 50 recipients across `:to`, `:cc` and `:bcc`, 10 MB per message including attachments.

Calls take a map or a keyword list. A key the function does not know raises `ArgumentError`, so a typo is never
silently dropped. Results are plain maps with snake case atom keys. The keys of `:metadata` and of a contact's
`:fields` are yours: they are never renamed and stay strings. Properties the API adds later come through untouched, so
an older release of this package does not break on a newer API.

## Send a batch

`Prawnwire.Emails.send_batch/2` sends up to 500 messages in one request and returns one result per message, in order.
A message the API refuses is not an error; check `:ok`.

```elixir
messages =
  for user <- users do
    %{from: "Ada <ada@example.com>", to: user.email, subject: "Your weekly summary", text: summary_for(user)}
  end

{:ok, results} = Prawnwire.Emails.send_batch(client, messages)

for {user, result} <- Enum.zip(users, results) do
  if result.ok,
    do: IO.puts("#{user.email} #{result.message_id}"),
    else: IO.puts(:stderr, "#{user.email} #{result.error_code} #{result.message}")
end
```

## Send with a template

Write a template once, then send it with the values for each message.

```elixir
{:ok, _template} =
  Prawnwire.Templates.create(client, %{
    name: "Receipt",
    alias: "receipt",
    subject: "Receipt {{receipt_id}}",
    html_body: "<p>Hi {{name}}, thanks for your order.</p>"
  })

{:ok, sent} =
  Prawnwire.Emails.send_with_template(client, %{
    from: "Northwind <billing@example.com>",
    to: "ada@example.com",
    template_alias: "receipt", # or template_id: 7
    template_model: %{"name" => "Ada", "receipt_id" => "R-7"}
  })

sent.message_id
```

`send_with_template/2` takes the keys of `send/2` except `:subject`, `:html`, `:text` and `:track_opens`, plus `:template_id` or
`:template_alias` and `:template_model`. The keys of the model are yours and are never renamed. A value the template writes outside any
section is required: leave it out and the call returns `{:error, %Prawnwire.Error{code: 1120}}`. `send_batch_with_templates/2` sends up
to 500 and returns one result per message, like `send_batch/2`.

`Prawnwire.Templates` has `list`, `get`, `edit`, `delete`, `stats` and `validate`. They need the `templates` scope.

## Swoosh

The adapter sends Swoosh emails through Prawnwire. Swoosh is an optional dependency: add it yourself.

```elixir
# mix.exs
{:swoosh, "~> 1.17"}

# config/config.exs: the adapter uses Req, so Swoosh needs no API client of its own
config :swoosh, :api_client, false

# config/runtime.exs
config :my_app, MyApp.Mailer,
  adapter: Swoosh.Adapters.Prawnwire,
  api_key: System.fetch_env!("PRAWNWIRE_API_KEY")

# lib/my_app/mailer.ex
defmodule MyApp.Mailer do
  use Swoosh.Mailer, otp_app: :my_app
end
```

```elixir
import Swoosh.Email

{:ok, %{id: message_id}} =
  new()
  |> from({"Ada", "ada@example.com"})
  |> to("grace@example.org")
  |> subject("Welcome")
  |> text_body("Hi Grace, welcome aboard.")
  |> put_provider_option(:tag, "welcome")
  |> MyApp.Mailer.deliver()
```

The provider options are `:tag`, `:message_stream`, `:track_opens` and `:metadata`. Text and HTML bodies, `cc`, `bcc`, a
single `reply_to`, headers and attachments (inline ones keep their `cid`) are sent. A refused message is
`{:error, %Prawnwire.Error{}}`. The adapter also implements `deliver_many/2` with the batch endpoint.

## Other functions

| Call | Does | Key scope |
|---|---|---|
| `Prawnwire.Emails.list(client, count: 50, status: "sent")` | Page of sent and queued messages: `%{total_count, messages}` | `email:read` |
| `Prawnwire.Emails.get(client, id)` | One message with bodies and delivery events | `email:read` |
| `Prawnwire.Suppressions.list/2`, `create/2`, `delete/2` | Addresses the organization will not send to | `email:read`, `email:send` |
| `Prawnwire.Domains.list/1`, `Prawnwire.Members.list/1` | The organization's domains and members | `domains:read`, `members:read` |
| `Prawnwire.Plans.list/1` | The public plans and newsletter tiers | none |
| `Prawnwire.Contacts.upsert/2`, `list/2`, `recent/2`, `get/2`, `add_tag/3`, `remove_tag/3` | Newsletter contacts | newsletter scopes |
| `Prawnwire.Lists.list/1`, `Prawnwire.Fields.list/1`, `Prawnwire.Tags.list/1` | Lists, custom fields and tags | newsletter scopes |
| `Prawnwire.Hooks.create/2`, `delete/2` | Newsletter event hooks | newsletter scopes |
| `Prawnwire.me(client)` | The organization and key you are authenticated as | none |

## Events, audiences and campaigns

The rest of the Newsletters API has one module each. Params and results are maps with snake case atom keys; documents you write
(`blocks`, `steps`, `criteria`, `fields`, `properties`) keep their own names. A call returns the object the API sent, without its `data` wrapper.
A key you leave out is not sent; a key set to `nil` is sent as `null`.

| Module | Functions |
|---|---|
| `Prawnwire.Events` | `send`, `batch`, `names`, `declare` |
| `Prawnwire.Contacts` | `batch`, `delete`, `suppression`, `suppression_remove`, `add_tag_by_user_id`, `remove_tag_by_user_id`; a contact is also found by `:user_id` |
| `Prawnwire.Lists`, `Prawnwire.Fields` | `get`, `create`, `update`, `delete`, `set_footer`; `Fields.create`, `Fields.delete` |
| `Segments`, `Forms`, `Goals` | `list`, `create`, `update`, `delete`; `Segments.count` |
| `Folders` | `list`, `create`, `rename`, `delete`, `move` |
| `Campaigns` | `list`, `create`, `get`, `update`, `duplicate`, `submit`, `schedule`, `pause`, `resume`, `cancel`, `report`, `attach_goal` |
| `Flows` | `list`, `create`, `get`, `update`, `duplicate`, `turn_on`, `turn_off`, `pause`, `resume`, `stop`, `backfill`, `report` |
| `Newsletters` | `render`, `check`, `test` |
| `Themes`, `Footers`, `Components`, `Assets` | `list`, `create`, `update`, `delete`, plus `set_default`, `get` and `upload` where they apply |
| `SendingAddresses` | `list` |
| `Prawnwire.Suppressions` | `settings`, `update_settings` |

```elixir
{:ok, _} =
  Prawnwire.Events.send(client, %{name: "plan_upgraded", user_id: "usr_42", properties: %{"plan" => "pro"}, idempotency_key: "evt-1"})

{:ok, campaign} = Prawnwire.Campaigns.get(client, campaign_id)
```

## Agent mailboxes

Give an AI agent or a test runner a mailbox of its own on your verified domain. Create a key with the
`agent_mailboxes` scope in the Prawnwire console (it creates mailboxes and uses the ones it created;
`agent_mailboxes:all` uses every one in the organization). See the
[agent mailbox docs](https://docs.prawnwire.com/agents/overview/) for kept and throwaway mailboxes, limits and rules.

```elixir
alias Prawnwire.AgentMailboxes
alias Prawnwire.AgentMailboxes.Messages

# A throwaway mailbox for a sign-up test: it only receives, and deletes itself after an hour.
started_at = DateTime.utc_now()

{:ok, mailbox} =
  AgentMailboxes.create(client, %{
    local_part: "walk-3",
    domain: "example.com",
    name: "Sign-up walk 3",
    kind: "throwaway",
    expires_in: 3600
  })

# ...trigger the email to mailbox.address, then read what arrived:
{:ok, %{messages: [first | _]}} = Messages.list(client, mailbox.address, since: started_at)
{:ok, mail} = Messages.get(client, mailbox.address, first.id)
mail.links # [%{url: "...", text: "..."}]

# A kept mailbox can send and answer in a thread:
{:ok, _sent} =
  Messages.send(client, "support-agent@example.com", %{
    to: "ada@example.com",
    text: "Thanks, we are looking into it.",
    reply_to_message_id: mail.id # the API's reply_to; it is not a Reply-To header
  })
```

| Call | Does | Endpoint |
|---|---|---|
| `AgentMailboxes.create(client, params)` | Create a kept or throwaway mailbox, with a mailbox key if asked | `POST /agent-mailboxes` |
| `AgentMailboxes.list(client, limit: 20)` | The mailboxes the key may use: `%{mailboxes, next_cursor}` | `GET /agent-mailboxes` |
| `AgentMailboxes.get(client, address)` | One mailbox | `GET /agent-mailboxes/{address}` |
| `AgentMailboxes.update(client, address, %{name: ..., expires_in: ...})` | Rename, or move a throwaway mailbox's expiry | `PATCH /agent-mailboxes/{address}` |
| `AgentMailboxes.delete(client, address)` | Queue the deletion; its keys stop at once | `DELETE /agent-mailboxes/{address}` |
| `AgentMailboxes.create_key(client, address, access: ..., days: ...)` | A `pwmk_` key for hosted MCP and the `prawnwire` command | `POST /agent-mailboxes/{address}/keys` |
| `AgentMailboxes.get_policy(client, address)` | Caps, pause switch, allow and block lists | `GET /agent-mailboxes/{address}/policy` |
| `AgentMailboxes.update_policy(client, address, changes)` | Change the caps, loop guard setting or pause switch | `PATCH /agent-mailboxes/{address}/policy` |
| `AgentMailboxes.replace_rules(client, address, rules)` | Replace the allow and block lists you pass | `PUT /agent-mailboxes/{address}/rules` |
| `Messages.list(client, address, since: ..., limit: ...)` | Inbox and Junk, newest arrival first: `%{messages, next_cursor}` | `GET /agent-mailboxes/{address}/messages` |
| `Messages.get(client, address, id)` | One message with `text`, `html`, `links` and `attachments` | `GET /agent-mailboxes/{address}/messages/{id}` |
| `Messages.send(client, address, params)` | Send, or reply with `reply_to_message_id` | `POST /agent-mailboxes/{address}/messages` |
| `Messages.download_attachment(client, address, id, attachment_id)` | `%{content, content_type, filename}` | `GET /agent-mailboxes/{address}/messages/{id}/attachments/{attachment_id}` |
| `Messages.move(client, address, id, folder)` | Move to `"inbox"`, `"archive"`, `"trash"` or `"junk"`; the answer has the new id | `POST /agent-mailboxes/{address}/messages/{id}/move` |
| `Messages.set_labels(client, address, id, %{add: [...], remove: [...]})` | Add and remove labels | `POST /agent-mailboxes/{address}/messages/{id}/labels` |
| `Threads.list(client, address, limit: ...)` | Conversations, newest activity first | `GET /agent-mailboxes/{address}/threads` |
| `Threads.get(client, address, thread_id)` | One conversation with its messages | `GET /agent-mailboxes/{address}/threads/{thread_id}` |
| `AgentWebhooks.create(client, %{url: ..., events: [...]})` | Add an endpoint; the `secret` is in this answer only | `POST /agent-webhooks` |
| `AgentWebhooks.list(client)` | Endpoints this key may see | `GET /agent-webhooks` |
| `AgentWebhooks.get(client, id)` | One endpoint | `GET /agent-webhooks/{id}` |
| `AgentWebhooks.delete(client, id)` | Delete an endpoint with its log | `DELETE /agent-webhooks/{id}` |
| `AgentWebhooks.deliveries(client, id, limit: ...)` | The delivery log: `%{deliveries, total}` | `GET /agent-webhooks/{id}/deliveries` |
| `AgentWebhooks.test(client, id)` | Queue a `webhook.test` delivery | `POST /agent-webhooks/{id}/test` |
| `AgentWebhooks.resend(client, id, delivery_id)` | Deliver an event again | `POST /agent-webhooks/{id}/deliveries/{delivery_id}/resend` |

Refusals are `Prawnwire.Error`s whose `code` is the API's string code: `"daily_cap"`, `"thread_cap"`,
`"allowance"`, `"paused"`, `"receive_only"`, `"loop_guard"`, `"recipient_blocked"`, `"recipient_not_allowed"`,
`"quota_throwaways"`, `"mailbox_not_ready"`, `"not_found"` and the rest listed in the docs.

## Webhooks

Prawnwire signs every event it sends to a webhook endpoint (the `secret` returned when you create it) in the
`Prawnwire-Signature` header. Verify the raw request body, before any JSON parsing:

```elixir
[header] = Plug.Conn.get_req_header(conn, "prawnwire-signature")

if Prawnwire.Webhooks.verify_signature(raw_body, header, "whsec_...") do
  # the event is from Prawnwire
end
```

`verify_signature/4` returns a boolean and never raises. It accepts a signed time up to 300 seconds from now; pass
`tolerance_seconds:` to change that (and `now:`, in Unix seconds, in tests). In Phoenix, capture the raw body with a
`:body_reader` for `Plug.Parsers`: parsing and re-encoding the JSON changes the bytes and breaks the signature.

## Errors

Every call returns `{:ok, result}` or `{:error, %Prawnwire.Error{}}`. The struct is also an exception, so you can
`raise` it.

```elixir
case Prawnwire.Emails.send(client, message) do
  {:ok, sent} ->
    sent.message_id

  {:error, %Prawnwire.Error{status: 429, retry_after: seconds}} ->
    Process.send_after(self(), {:retry, message}, (seconds || 60) * 1000)

  {:error, %Prawnwire.Error{code: 405}} ->
    :daily_limit_reached

  {:error, %Prawnwire.Error{} = error} ->
    raise error
end
```

| Field | Meaning |
|---|---|
| `status` | HTTP status. `0` when there was no response. |
| `code` | The API's string code (`"unauthorized"`, `"insufficient_scope"`), the Postmark error code number (`10` invalid key, `300` invalid message, `400` From domain not verified, `405` daily limit, `406` all recipients suppressed, `701` message not found), or a client code. |
| `message` | A human readable message. |
| `retry_after` | Seconds to wait, from `Retry-After` on a 429. |
| `cause` | The underlying exception for network failures and timeouts. |

Client codes: `"missing_api_key"` (raised by `Prawnwire.client/1` when there is no key), `"network_error"`,
`"timeout"` (default 30 seconds), `"invalid_response"` and `"http_error"` (an answer that is not the API's JSON). The
error is chosen by the shape of the response body, not by the route: `{"ErrorCode": 10, "Message": "..."}`,
`{"error": {"code": "...", "message": "..."}}`, or neither.

**The client never retries.** Req retries failed requests by default; this package turns that off, because a retry
after a timeout can send the same email twice (`POST /email` has no idempotency key). Decide for yourself, using
`retry_after` and the error's `code`.

## Test keys

A key that starts with `pw_test_` runs every check a live key does and answers like a real send, with a
`message_id`, but queues nothing and counts toward no limit. Use it in CI and local development. Test-key message ids
do not exist in activity, so `Prawnwire.Emails.get/2` on one answers code `701`.

## Options

```elixir
Prawnwire.client(
  api_key: "pw_live_...",                  # default: config :prawnwire, :api_key, then PRAWNWIRE_API_KEY
  base_url: "https://api.prawnwire.com/v1", # default
  timeout: 30_000,                          # milliseconds for the whole exchange; 0 turns it off
  req_options: []                           # extra options for Req.request/1, such as connect_options
)
```

The same keys can be set once for the whole application with `config :prawnwire, ...`. The client keeps no
per-request state, so one client can be shared by any number of processes. Its API key is redacted when you
`inspect` it.

## The API

Prawnwire's send API is Postmark-compatible: same paths under `https://api.prawnwire.com/v1`, same field names, same
error codes. See the [Postmark Email API](https://postmarkapp.com/developer/api/email-api) for the wire format. This
package maps it to snake case atoms.

## Development

The tests run every case of the shared conformance suite (`test/fixtures/cases.json`) against a real HTTP server on a
free local port, plus every webhook signature vector and the Swoosh adapter:

```sh
mix deps.get
mix test --max-cases 3
mix format --check-formatted
mix compile --warnings-as-errors
mix hex.build
```

### Releasing (maintainers)

A GitHub Actions workflow (`.github/workflows/release.yml`) publishes to Hex when a tag that starts with `v` is
pushed, after the tests pass. It needs a repository secret named `HEX_API_KEY` (a Hex API key with write access to the
`prawnwire` package: `mix hex.user key generate --key-name ci --permission api:write`). Bump `@version` in `mix.exs`
and add a CHANGELOG entry, merge, then tag the merge commit `v<version>` and push the tag. The workflow refuses a tag
that does not match the version in `mix.exs`.

## License

MIT
