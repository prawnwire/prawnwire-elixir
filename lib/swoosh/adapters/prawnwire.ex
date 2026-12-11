if Code.ensure_loaded?(Swoosh.Adapter) do
  defmodule Swoosh.Adapters.Prawnwire do
    @moduledoc """
    A [Swoosh](https://hexdocs.pm/swoosh) adapter that sends email through Prawnwire.

    Swoosh is an optional dependency of this package: add `{:swoosh, "~> 1.17"}` to your own dependencies to use it.
    The adapter makes its HTTP calls with this package's client (Req), not with `Swoosh.ApiClient`. Swoosh still
    starts its own API client when your application boots, so add `config :swoosh, :api_client, false` unless you
    send through another adapter that needs one.

    ## Example

        # config/runtime.exs
        config :my_app, MyApp.Mailer,
          adapter: Swoosh.Adapters.Prawnwire,
          api_key: System.fetch_env!("PRAWNWIRE_API_KEY")

        # lib/my_app/mailer.ex
        defmodule MyApp.Mailer do
          use Swoosh.Mailer, otp_app: :my_app
        end

        import Swoosh.Email

        new()
        |> from({"Ada", "ada@example.com"})
        |> to("grace@example.org")
        |> subject("Welcome")
        |> text_body("Hi Grace, welcome aboard.")
        |> MyApp.Mailer.deliver()
        # => {:ok, %{id: "9d1f7c3a-..."}}

    ## Configuration

    All keys are optional, and fall back like the options of `Prawnwire.client/1`: `:api_key` (then
    `config :prawnwire, :api_key`, then the `PRAWNWIRE_API_KEY` environment variable), `:base_url`, `:timeout` in
    milliseconds and `:req_options`.

    ## Provider options

    Set them with `Swoosh.Email.put_provider_option/3`:

      * `:tag` - the message tag.
      * `:message_stream` - `"broadcast"` sends to a newsletter audience.
      * `:track_opens` - a boolean.
      * `:metadata` - a map of string keys to string values.

    The email's headers, attachments (inline ones keep their `cid`) and a single `reply_to` are sent. A failed
    delivery is `{:error, %Prawnwire.Error{}}`. A successful one is `{:ok, %{id: message_id}}`.
    """

    use Swoosh.Adapter

    alias Swoosh.{Attachment, Email}

    @client_options [:api_key, :base_url, :timeout, :req_options]

    @impl Swoosh.Adapter
    def deliver(%Email{} = email, config) do
      case Prawnwire.Emails.send(client(config), params(email)) do
        {:ok, sent} -> {:ok, %{id: sent.message_id}}
        {:error, error} -> {:error, error}
      end
    end

    @doc """
    Sends several emails in one request. Returns `{:ok, results}` with one element per email, in order:
    `{:ok, %{id: message_id}}` or `{:error, %Prawnwire.Error{}}` for an email the API refused (its `status` is the
    batch request's `200` and its `code` the email style error code). It returns an error only when the whole
    request fails.
    """
    @impl Swoosh.Adapter
    def deliver_many(emails, config) do
      with {:ok, results} <- Prawnwire.Emails.send_batch(client(config), Enum.map(emails, &params/1)) do
        {:ok,
         Enum.map(results, fn
           %{ok: true, message_id: id} ->
             {:ok, %{id: id}}

           %{ok: false, error_code: code, message: message} ->
             {:error, %Prawnwire.Error{status: 200, code: code, message: message}}
         end)}
      end
    end

    defp client(config), do: config |> Keyword.take(@client_options) |> Prawnwire.client()

    defp params(%Email{} = email) do
      options = email.provider_options

      Map.new(
        [
          from: format(email.from),
          to: Enum.map(email.to, &format/1),
          cc: present(Enum.map(email.cc, &format/1)),
          bcc: present(Enum.map(email.bcc, &format/1)),
          reply_to: reply_to(email.reply_to),
          subject: present(email.subject),
          text: email.text_body,
          html: email.html_body,
          headers: present(email.headers),
          attachments: present(Enum.map(email.attachments, &attachment/1)),
          tag: options[:tag],
          message_stream: options[:message_stream],
          track_opens: options[:track_opens],
          metadata: options[:metadata]
        ],
        & &1
      )
    end

    defp present(value) when value in [nil, "", [], %{}], do: nil
    defp present(value), do: value

    defp reply_to(nil), do: nil
    defp reply_to(list) when is_list(list), do: present(Enum.map(list, &format/1))
    defp reply_to(recipient), do: [format(recipient)]

    defp attachment(%Attachment{} = attachment) do
      %{
        filename: attachment.filename,
        content: Attachment.get_content(attachment, :base64),
        content_type: attachment.content_type,
        content_id: if(attachment.type == :inline, do: attachment.cid)
      }
    end

    # {"Ada", "ada@example.com"} => "Ada <ada@example.com>". A name with special characters is quoted.
    defp format({name, address}) when name in [nil, ""], do: address

    defp format({name, address}) do
      if name =~ ~r/[",;:<>@()\[\]\\]/ do
        ~s("#{name |> String.replace("\\", "\\\\") |> String.replace(~s("), ~s(\\"))}" <#{address}>)
      else
        "#{name} <#{address}>"
      end
    end
  end
end
