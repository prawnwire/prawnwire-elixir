defmodule Prawnwire.Wire do
  @moduledoc false
  # Conversions between Elixir values and the API's JSON.

  # Response properties holding the caller's own keys: they are never renamed.
  @user_data ~w(Metadata fields properties TemplateModel TestRenderModel SuggestedTemplateModel blocks trigger config scope
                criteria rule style list_blocks all_blocks goal lanes steps lists event email)

  @doc "The params as a map, raising ArgumentError for a key that is not in `allowed`."
  @spec params!(map() | keyword(), [atom()]) :: map()
  def params!(params, allowed) do
    map = Map.new(params)

    case Map.keys(map) -- allowed do
      [] ->
        map

      unknown ->
        raise ArgumentError,
              "unknown key(s) #{inspect(unknown)}, expected only #{inspect(allowed)}"
    end
  end

  @doc "Raises ArgumentError when a required key is missing from the params."
  @spec require!(map(), [atom()]) :: :ok
  def require!(params, required) do
    case Enum.reject(required, &Map.has_key?(params, &1)) do
      [] -> :ok
      missing -> raise ArgumentError, "missing required key(s) #{inspect(missing)}"
    end
  end

  @doc "The body of the keys the caller gave, under their wire names. A key set to `nil` is sent as `null`."
  @spec pick(map(), [{String.t(), atom()}]) :: map()
  def pick(params, names) do
    for {wire, key} <- names, Map.has_key?(params, key), into: %{}, do: {wire, Map.fetch!(params, key)}
  end

  @doc "An answer with `:data` and nothing else is that `:data`."
  @spec data(term()) :: term()
  def data(%{data: data} = answer) when map_size(answer) == 1, do: data
  def data(answer), do: answer

  @doc "The map without its `nil` values: a parameter the caller did not set is never sent."
  @spec compact(map()) :: map()
  def compact(map), do: map |> Enum.reject(fn {_key, value} -> is_nil(value) end) |> Map.new()

  @doc ~S|"MessageID" => :message_id, "next_cursor" => :next_cursor|
  @spec snake(String.t()) :: atom()
  def snake(name) do
    name
    |> String.replace(~r/([A-Z]+)([A-Z][a-z])/, "\\1_\\2")
    |> String.replace(~r/([a-z\d])([A-Z])/, "\\1_\\2")
    |> String.downcase()
    |> String.to_atom()
  end

  @doc "A decoded response with its property names as snake case atoms. Unknown properties come along."
  @spec from_wire(term()) :: term()
  def from_wire(value) when is_map(value) do
    Map.new(value, fn {key, item} -> {snake(key), if(key in @user_data, do: item, else: from_wire(item))} end)
  end

  def from_wire(value) when is_list(value), do: Enum.map(value, &from_wire/1)
  def from_wire(value), do: value

  @doc "Percent-encodes one path segment or query value: every UTF-8 byte but `A-Za-z0-9-_.~` becomes `%XX`."
  @spec encode(term()) :: String.t()
  def encode(value), do: value |> timestamp() |> to_string() |> URI.encode(&URI.char_unreserved?/1)

  @doc "The query string of the parameters that are set, with its leading `?`, or an empty string."
  @spec query_string([{atom() | String.t(), term()}]) :: String.t()
  def query_string(params) do
    case for({key, value} <- params, not is_nil(value), do: "#{key}=#{encode(value)}") do
      [] -> ""
      pairs -> "?" <> Enum.join(pairs, "&")
    end
  end

  @doc "A `DateTime` as ISO 8601 in UTC with a trailing `Z`. Anything else is sent unchanged."
  @spec timestamp(term()) :: term()
  def timestamp(%DateTime{} = value) do
    value |> DateTime.to_unix(:millisecond) |> DateTime.from_unix!(:millisecond) |> DateTime.to_iso8601()
  end

  def timestamp(value), do: value

  @doc "A list of addresses as the comma separated string the send endpoint takes."
  @spec addresses(String.t() | [String.t()] | nil) :: String.t() | nil
  def addresses(value) when is_list(value), do: Enum.join(value, ", ")
  def addresses(value), do: value
end
