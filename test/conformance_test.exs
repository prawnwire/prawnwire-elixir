defmodule Prawnwire.ConformanceTest do
  # Runs every case of cases.json against a real local HTTP server, and every webhook signature vector.
  use ExUnit.Case, async: false

  alias Prawnwire.{Error, MockServer, Neutral}

  @fixtures "test/fixtures/cases.json" |> File.read!() |> Jason.decode!()
  @cases Map.fetch!(@fixtures, "cases")
  @vectors Map.fetch!(@fixtures, "webhookSignatureCases")
  @constants Map.fetch!(@fixtures, "constants")

  @expected_cases 267
  @expected_vectors 19
  @expected_operations 46 + 89 + 2

  setup do
    System.delete_env("PRAWNWIRE_API_KEY")
    Application.delete_env(:prawnwire, :api_key)
    on_exit(fn -> System.delete_env("PRAWNWIRE_API_KEY") end)
  end

  test "every case in cases.json runs and passes" do
    {executed, failures} =
      Enum.reduce(@cases, {0, []}, fn kase, {executed, failures} ->
        case run_case(kase) do
          :ok -> {executed + 1, failures}
          {:error, reason} -> {executed + 1, ["#{kase["id"]}: #{kase["description"]}\n    #{reason}" | failures]}
        end
      end)

    assert failures == [],
           "#{length(failures)} of #{executed} cases failed:\n#{failures |> Enum.reverse() |> Enum.join("\n")}"

    assert executed == length(@cases)
    assert executed == @expected_cases, "the contract changed: update the expected number of cases"
  end

  test "every case names an operation the SDK has, and all 46 operations are covered" do
    operations = @cases |> Enum.map(& &1["operation"]) |> MapSet.new() |> MapSet.delete("client.construct")
    assert MapSet.equal?(operations, MapSet.new(Neutral.operations()))
    assert MapSet.size(operations) == @expected_operations
  end

  test "every webhook signature vector runs and passes" do
    failures =
      Enum.flat_map(@vectors, fn vector ->
        actual =
          Prawnwire.Webhooks.verify_signature(vector["payload"], vector["header"], vector["secret"],
            tolerance_seconds: vector["toleranceSeconds"],
            now: vector["now"]
          )

        if actual == vector["valid"], do: [], else: ["#{vector["id"]}: expected #{vector["valid"]}, got #{actual}"]
      end)

    assert failures == []
    assert length(@vectors) == @expected_vectors, "the contract changed: update the expected number of vectors"
  end

  defp run_case(kase) do
    server = MockServer.start(kase["request"], kase["response"])

    try do
      configure_environment(kase)
      outcome = call(kase, server)
      expect = kase["expect"]

      with :ok <- check_mismatches(server),
           :ok <- check_outcome(expect, outcome) do
        check_count(kase, server)
      end
    rescue
      exception -> {:error, Exception.format(:error, exception, __STACKTRACE__)}
    after
      MockServer.stop(server)
    end
  end

  defp configure_environment(kase) do
    System.delete_env("PRAWNWIRE_API_KEY")
    for {name, value} <- get_in(kase, ["client", "env"]) || %{}, do: System.put_env(name, value)
  end

  # {:ok, neutral value} or {:error, %Prawnwire.Error{}}
  defp call(kase, server) do
    client = build_client(kase["client"] || %{}, server)

    if kase["operation"] == "client.construct" do
      {:ok, nil}
    else
      case Neutral.call(kase["operation"], client, kase["input"]) do
        {:ok, value} ->
          if String.ends_with?(kase["operation"], "downloadAttachment"),
            do: {:ok, Neutral.download(value)},
            else: {:ok, Neutral.result(value)}

        {:error, %Error{}} = error ->
          error
      end
    end
  rescue
    error in Error -> {:error, error}
  end

  defp build_client(settings, server) do
    options = [
      base_url: settings |> Map.get("baseUrl", "{MOCK_BASE}") |> String.replace("{MOCK_BASE}", server.base_url)
    ]

    key = if Map.has_key?(settings, "apiKey"), do: settings["apiKey"], else: @constants["apiKey"]
    options = if key, do: Keyword.put(options, :api_key, key), else: options
    options = if settings["timeoutMs"], do: Keyword.put(options, :timeout, settings["timeoutMs"]), else: options
    Prawnwire.client(options)
  end

  defp check_mismatches(server) do
    case MockServer.mismatches(server) do
      [] -> :ok
      mismatches -> {:error, "the server saw a request that differs: #{Enum.join(mismatches, "; ")}"}
    end
  end

  defp check_outcome(%{"error" => expected}, {:error, %Error{} = error}) do
    # The case words the missing key message in Node syntax; this is the same sentence in Elixir's.
    message = String.replace(expected["message"], "new Prawnwire(apiKey)", "Prawnwire.client(api_key: ...)")

    checks = [
      {expected["status"] === error.status, "status #{inspect(error.status)}, expected #{expected["status"]}"},
      {expected["code"] === error.code, "code #{inspect(error.code)}, expected #{inspect(expected["code"])}"},
      {expected["retryAfter"] === error.retry_after,
       "retry_after #{inspect(error.retry_after)}, expected #{inspect(expected["retryAfter"])}"},
      {if(expected["messageExact"] == false,
         do: String.starts_with?(error.message, message),
         else: error.message == message
       ), "message #{inspect(error.message)}, expected #{inspect(message)}"},
      {not String.contains?(error.message, @constants["apiKey"]), "the message contains the API key"}
    ]

    first_failure(checks)
  end

  defp check_outcome(%{"error" => expected}, {:ok, value}),
    do: {:error, "expected the error #{inspect(expected)}, got the result #{inspect(value)}"}

  defp check_outcome(%{"result" => _expected}, {:error, error}),
    do: {:error, "expected a result, got #{inspect(error)}"}

  defp check_outcome(%{"result" => expected} = expect, {:ok, value}) do
    absent = for key <- expect["absentKeys"] || [], is_map(value), is_map_key(value, key), do: key

    cond do
      value != expected -> {:error, "result #{inspect(value)}, expected #{inspect(expected)}"}
      absent != [] -> {:error, "keys that must be absent: #{inspect(absent)}"}
      true -> :ok
    end
  end

  defp check_count(kase, server) do
    expected = kase["expect"]["requestCount"] || if(kase["operation"] == "client.construct", do: 0, else: 1)
    actual = length(MockServer.requests(server))
    if actual == expected, do: :ok, else: {:error, "the server saw #{actual} requests, expected #{expected}"}
  end

  defp first_failure(checks) do
    case Enum.find(checks, fn {ok, _reason} -> not ok end) do
      nil -> :ok
      {_ok, reason} -> {:error, reason}
    end
  end
end
