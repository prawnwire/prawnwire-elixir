defmodule Prawnwire.WebhooksTest do
  use ExUnit.Case, async: true

  alias Prawnwire.Webhooks

  @secret "whsec_test_secret"
  @payload ~s({"id":"evt_1"})

  defp header(timestamp, payload \\ @payload) do
    signature = :crypto.mac(:hmac, :sha256, @secret, "#{timestamp}.#{payload}") |> Base.encode16(case: :lower)
    "t=#{timestamp},v1=#{signature}"
  end

  test "uses the clock and a 300 second tolerance by default" do
    now = System.os_time(:second)
    assert Webhooks.verify_signature(@payload, header(now - 10), @secret)
    refute Webhooks.verify_signature(@payload, header(now - 3_600), @secret)
  end

  test "the tolerance applies to a signed time in the future too" do
    refute Webhooks.verify_signature(@payload, header(1_000 + 301), @secret, now: 1_000)
    assert Webhooks.verify_signature(@payload, header(1_000 + 300), @secret, now: 1_000)
  end

  test "bytes work as the payload, and a changed byte fails" do
    assert Webhooks.verify_signature(<<255, 0, 1>>, header(1_000, <<255, 0, 1>>), @secret, now: 1_000)
    refute Webhooks.verify_signature(<<255, 0, 2>>, header(1_000, <<255, 0, 1>>), @secret, now: 1_000)
  end

  test "bad input is false and never raises" do
    for {payload, header, secret} <- [
          {nil, header(1_000), @secret},
          {@payload, nil, @secret},
          {@payload, header(1_000), nil},
          {@payload, "", @secret},
          {@payload, "garbage", @secret},
          {@payload, "t=abc,v1=00", @secret},
          {@payload, "t=1000,v1=xyz", @secret},
          {@payload, "t=1000,v1=abc", @secret}
        ] do
      refute Webhooks.verify_signature(payload, header, secret, now: 1_000)
    end
  end
end
