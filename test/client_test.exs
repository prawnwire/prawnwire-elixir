defmodule Prawnwire.ClientTest do
  use ExUnit.Case, async: false

  alias Prawnwire.{Client, Error}

  @key "pw_live_abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ"

  setup do
    System.delete_env("PRAWNWIRE_API_KEY")
    Application.delete_env(:prawnwire, :api_key)
    Application.delete_env(:prawnwire, :timeout)

    on_exit(fn ->
      System.delete_env("PRAWNWIRE_API_KEY")
      Application.delete_env(:prawnwire, :api_key)
      Application.delete_env(:prawnwire, :timeout)
    end)
  end

  test "the options are used, with the production API and a 30 second timeout as defaults" do
    assert %Client{api_key: @key, base_url: "https://api.prawnwire.com/v1", timeout: 30_000, req_options: []} =
             Prawnwire.client(api_key: @key)

    assert %Client{base_url: "http://localhost:4000/v1", timeout: 0} =
             Prawnwire.client(api_key: @key, base_url: "http://localhost:4000/v1//", timeout: 0)
  end

  test "the key comes from the option, then the application config, then the environment" do
    System.put_env("PRAWNWIRE_API_KEY", "from_env")
    assert Prawnwire.client().api_key == "from_env"

    Application.put_env(:prawnwire, :api_key, "from_config")
    assert Prawnwire.client().api_key == "from_config"
    assert Prawnwire.client(api_key: "from_option").api_key == "from_option"
  end

  test "the application config also sets the timeout" do
    Application.put_env(:prawnwire, :timeout, 5_000)
    assert Prawnwire.client(api_key: @key).timeout == 5_000
    assert Prawnwire.client(api_key: @key, timeout: 100).timeout == 100
  end

  test "a missing key raises the SDK's error before any request" do
    error = assert_raise Error, fn -> Prawnwire.client() end
    assert %Error{status: 0, code: "missing_api_key", retry_after: nil} = error
  end

  test "an unknown option is refused" do
    assert_raise ArgumentError, fn -> Prawnwire.client(api_key: @key, timout: 1) end
  end

  test "inspect redacts the API key" do
    client = Prawnwire.client(api_key: @key)
    refute inspect(client) =~ @key
    assert inspect(client) =~ "[REDACTED]"
  end

  test "a request with an unknown key is refused instead of silently dropping the key" do
    client = Prawnwire.client(api_key: @key)

    assert_raise ArgumentError, ~r/unknown key/, fn ->
      Prawnwire.Emails.send(client, %{from: "a@example.com", replyto: "b@example.com"})
    end
  end
end
