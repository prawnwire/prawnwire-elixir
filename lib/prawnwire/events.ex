defmodule Prawnwire.Events do
  @moduledoc """
  Events about your contacts. They start flows and show in a contact's history.
  """

  import Kernel, except: [send: 2]

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  Send an event about a contact.

  Keys: `:name`, `:email`, `:user_id`, `:properties`, `:fields`, `:lists`, `:consent_statement`, `:occurred_at`, `:idempotency_key`. Required: `:name`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec send(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def send(%Client{} = client, params) do
    p =
      Wire.params!(params, [
        :name,
        :email,
        :user_id,
        :properties,
        :fields,
        :lists,
        :consent_statement,
        :occurred_at,
        :idempotency_key
      ])

    Wire.require!(p, [:name])

    body =
      Wire.pick(p, [
        {"name", :name},
        {"email", :email},
        {"user_id", :user_id},
        {"properties", :properties},
        {"fields", :fields},
        {"lists", :lists},
        {"consent_statement", :consent_statement},
        {"occurred_at", :occurred_at}
      ])

    headers = for {name, key} <- [{"Idempotency-Key", :idempotency_key}], p[key], do: {name, p[key]}
    client |> Transport.submit(:post, "/events", body, headers) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Record up to 1,000 events.
  """
  @spec batch(Client.t(), [map()]) :: Prawnwire.result(term())
  def batch(%Client{} = client, events) do
    client |> Transport.submit(:post, "/events/batch", %{"events" => events}) |> Transport.map(&Wire.data/1)
  end

  @doc """
  List event names.
  """
  @spec names(Client.t()) :: Prawnwire.result(term())
  def names(%Client{} = client) do
    client |> Transport.fetch("/events/names") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Declare an event name and its property types.

  Keys: `:name`, `:properties`. Required: `:name`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec declare(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def declare(%Client{} = client, params) do
    p = Wire.params!(params, [:name, :properties])
    Wire.require!(p, [:name])
    body = Wire.pick(p, [{"name", :name}, {"properties", :properties}])
    client |> Transport.submit(:post, "/events/names", body) |> Transport.map(&Wire.data/1)
  end
end
