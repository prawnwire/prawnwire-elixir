defmodule Swoosh.Adapters.PrawnwireTest do
  use ExUnit.Case, async: false

  import Swoosh.Email

  alias Prawnwire.{Error, MockServer}

  @key "pw_live_abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ"

  defmodule Mailer do
    use Swoosh.Mailer, otp_app: :prawnwire
  end

  @sent %{
    "To" => "grace@example.org",
    "SubmittedAt" => "2026-12-10T09:30:00.123Z",
    "MessageID" => "9d1f7c3a-0000-4000-8000-000000000001",
    "ErrorCode" => 0,
    "Message" => "OK"
  }

  # Runs the fun with a server that answers every request with `response`, and stops the server afterwards.
  defp with_server(response, fun) do
    server = MockServer.start(nil, response)

    try do
      fun.(server)
    after
      MockServer.stop(server)
    end
  end

  defp config(server), do: [api_key: @key, base_url: server.base_url]

  defp json(body, status \\ 200), do: %{"status" => status, "body" => body}

  defp sent_body(server) do
    assert [request] = MockServer.requests(server)
    assert request.method == "POST"
    assert request.path == "/v1/email"
    Jason.decode!(request.body)
  end

  test "sends a message and returns its id" do
    with_server(json(@sent), fn server ->
      email =
        new()
        |> from({"Ada Example", "ada@example.com"})
        |> to([{"Grace", "grace@example.org"}, "linus@example.org"])
        |> cc("cc@example.org")
        |> bcc({"Hidden", "bcc@example.org"})
        |> reply_to({"Support", "support@example.com"})
        |> subject("Welcome")
        |> text_body("Hi")
        |> html_body("<p>Hi</p>")

      assert {:ok, %{id: "9d1f7c3a-0000-4000-8000-000000000001"}} =
               Swoosh.Adapters.Prawnwire.deliver(email, config(server))

      assert sent_body(server) == %{
               "From" => "Ada Example <ada@example.com>",
               "To" => "Grace <grace@example.org>, linus@example.org",
               "Cc" => "cc@example.org",
               "Bcc" => "Hidden <bcc@example.org>",
               "ReplyTo" => "Support <support@example.com>",
               "Subject" => "Welcome",
               "TextBody" => "Hi",
               "HtmlBody" => "<p>Hi</p>"
             }

      [request] = MockServer.requests(server)
      assert {"authorization", "Bearer " <> @key} in request.headers
    end)
  end

  test "quotes a display name that needs it and leaves out what the email does not have" do
    with_server(json(@sent), fn server ->
      email = new() |> from({"Doe, Jane", "jane@example.com"}) |> to("grace@example.org") |> text_body("Hi")

      assert {:ok, _sent} = Swoosh.Adapters.Prawnwire.deliver(email, config(server))

      assert sent_body(server) == %{
               "From" => ~s("Doe, Jane" <jane@example.com>),
               "To" => "grace@example.org",
               "TextBody" => "Hi"
             }
    end)
  end

  test "sends headers, attachments (inline ones with their cid) and the provider options" do
    with_server(json(@sent), fn server ->
      email =
        new()
        |> from("ada@example.com")
        |> to("grace@example.org")
        |> subject("Logo")
        |> html_body(~s(<img src="cid:logo">))
        |> header("X-Trace", "abc-123")
        |> attachment(Swoosh.Attachment.new({:data, "hello"}, filename: "hello.txt", content_type: "text/plain"))
        |> attachment(
          Swoosh.Attachment.new({:data, <<0, 1, 2>>},
            filename: "logo.png",
            content_type: "image/png",
            type: :inline,
            cid: "logo"
          )
        )
        |> put_provider_option(:tag, "welcome")
        |> put_provider_option(:message_stream, "broadcast")
        |> put_provider_option(:track_opens, true)
        |> put_provider_option(:metadata, %{"plan" => "pro"})

      assert {:ok, _sent} = Swoosh.Adapters.Prawnwire.deliver(email, config(server))

      body = update_in(sent_body(server), ["Attachments"], &Enum.sort_by(&1, fn attachment -> attachment["Name"] end))

      assert body == %{
               "From" => "ada@example.com",
               "To" => "grace@example.org",
               "Subject" => "Logo",
               "HtmlBody" => ~s(<img src="cid:logo">),
               "Headers" => [%{"Name" => "X-Trace", "Value" => "abc-123"}],
               "Attachments" => [
                 %{"Name" => "hello.txt", "Content" => Base.encode64("hello"), "ContentType" => "text/plain"},
                 %{
                   "Name" => "logo.png",
                   "Content" => Base.encode64(<<0, 1, 2>>),
                   "ContentType" => "image/png",
                   "ContentID" => "logo"
                 }
               ],
               "Tag" => "welcome",
               "MessageStream" => "broadcast",
               "TrackOpens" => true,
               "Metadata" => %{"plan" => "pro"}
             }
    end)
  end

  test "a refused message is an error with the API's code" do
    with_server(json(%{"ErrorCode" => 405, "Message" => "You have reached the daily limit."}, 422), fn server ->
      email = new() |> from("ada@example.com") |> to("grace@example.org") |> text_body("Hi")

      assert {:error, %Error{status: 422, code: 405, message: "You have reached the daily limit."}} =
               Swoosh.Adapters.Prawnwire.deliver(email, config(server))

      assert length(MockServer.requests(server)) == 1
    end)
  end

  test "deliver_many sends one batch and returns one result per email" do
    answers = [@sent, %{"ErrorCode" => 406, "Message" => "All recipients are suppressed."}]

    with_server(json(answers), fn server ->
      emails =
        for to <- ["grace@example.org", "linus@example.org"],
            do: new() |> from("ada@example.com") |> to(to) |> text_body("Hi")

      assert {:ok, [{:ok, %{id: "9d1f7c3a-0000-4000-8000-000000000001"}}, {:error, error}]} =
               Swoosh.Adapters.Prawnwire.deliver_many(emails, config(server))

      assert %Error{code: 406, message: "All recipients are suppressed."} = error
      assert [%{path: "/v1/email/batch"}] = MockServer.requests(server)
    end)
  end

  test "works through a Swoosh mailer" do
    with_server(json(@sent), fn server ->
      email = new() |> from("ada@example.com") |> to("grace@example.org") |> text_body("Hi")

      assert {:ok, %{id: "9d1f7c3a-0000-4000-8000-000000000001"}} =
               Mailer.deliver(email, [adapter: Swoosh.Adapters.Prawnwire] ++ config(server))
    end)
  end
end
