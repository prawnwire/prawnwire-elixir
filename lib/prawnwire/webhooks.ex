defmodule Prawnwire.Webhooks do
  @moduledoc """
  Checks the signature of an event Prawnwire sends to your webhook endpoint.

  Prawnwire signs each delivery with the endpoint's secret and sends the signature in the `Prawnwire-Signature`
  header: `t=<unix seconds>,v1=<hex>`. Verify the **raw** request body, before any JSON parsing. In Phoenix, keep it
  with a `:body_reader` for `Plug.Parsers` that stores `conn.assigns.raw_body`.

      def create(conn, _params) do
        [header] = Plug.Conn.get_req_header(conn, "prawnwire-signature")

        if Prawnwire.Webhooks.verify_signature(conn.assigns.raw_body, header, secret) do
          # handle the event
          send_resp(conn, 200, "")
        else
          send_resp(conn, 400, "")
        end
      end
  """

  import Bitwise

  @default_tolerance_seconds 300

  @doc """
  True when `header` (the `Prawnwire-Signature` header) is the signature of `payload` made with `secret`, no more
  than the tolerance before `now` or after it. Never raises on bad input; it returns `false`.

  `payload` is the request body exactly as received. `secret` is the endpoint secret including its `whsec_` prefix.

  Options:

    * `:tolerance_seconds` - how far the signed time may be from `now`. Defaults to `300`. An age of exactly the
      tolerance is accepted.
    * `:now` - the current Unix time in seconds. Defaults to the clock; set it in tests.
  """
  @spec verify_signature(binary(), String.t(), String.t(), keyword()) :: boolean()
  def verify_signature(payload, header, secret, opts \\ [])

  def verify_signature(payload, header, secret, opts)
      when is_binary(payload) and is_binary(header) and is_binary(secret) do
    tolerance = Keyword.get(opts, :tolerance_seconds) || @default_tolerance_seconds
    now = Keyword.get(opts, :now) || System.os_time(:second)

    with {:ok, timestamp, signature} <- parse(header),
         true <- abs(now - String.to_integer(timestamp)) <= tolerance do
      expected = :crypto.mac(:hmac, :sha256, secret, [timestamp, ".", payload])
      secure_equal?(expected, signature)
    else
      _invalid -> false
    end
  end

  def verify_signature(_payload, _header, _secret, _opts), do: false

  # {:ok, t, signature_bytes}, or :error when either is missing or malformed.
  defp parse(header) do
    parts =
      for part <- String.split(header, ","), [name, value] <- [String.split(part, "=", parts: 2)], reduce: %{} do
        acc -> Map.put_new(acc, name, value)
      end

    with %{"t" => timestamp, "v1" => hex} <- parts,
         true <- timestamp =~ ~r/\A-?\d+\z/,
         true <- hex =~ ~r/\A([0-9a-fA-F]{2})+\z/ do
      {:ok, timestamp, Base.decode16!(hex, case: :mixed)}
    else
      _malformed -> :error
    end
  end

  # Compares in constant time for equal lengths.
  defp secure_equal?(left, right) when byte_size(left) == byte_size(right) do
    left |> :crypto.exor(right) |> :binary.bin_to_list() |> Enum.reduce(0, &bor/2) == 0
  end

  defp secure_equal?(_left, _right), do: false
end
