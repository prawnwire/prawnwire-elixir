defmodule Prawnwire.Flows do
  @moduledoc """
  Automated flows.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  List flows.

  Options: `:list_id`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def list(%Client{} = client, params \\ %{}) do
    p = Wire.params!(params, [:list_id])
    client |> Transport.fetch("/flows", [{"list_id", p[:list_id]}]) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Create a flow, off.

  Keys: `:list_id`, `:name`, `:trigger`, `:reentry`, `:reentry_days`, `:segment_id`, `:audience`, `:steps`. Required: `:list_id`, `:name`, `:trigger`, `:steps`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params) do
    p = Wire.params!(params, [:list_id, :name, :trigger, :reentry, :reentry_days, :segment_id, :audience, :steps])
    Wire.require!(p, [:list_id, :name, :trigger, :steps])

    body =
      Wire.pick(p, [
        {"list_id", :list_id},
        {"name", :name},
        {"trigger", :trigger},
        {"reentry", :reentry},
        {"reentry_days", :reentry_days},
        {"segment_id", :segment_id},
        {"audience", :audience},
        {"steps", :steps}
      ])

    client |> Transport.submit(:post, "/flows", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  A flow with its steps and each email's sends.
  """
  @spec get(Client.t(), String.t()) :: Prawnwire.result(term())
  def get(%Client{} = client, flow_id) do
    client |> Transport.fetch("/flows/#{Wire.encode(flow_id)}") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Edit a flow, naming the revision it edits.

  Keys: `:revision`, `:name`, `:trigger`, `:reentry`, `:reentry_days`, `:segment_id`, `:audience`, `:steps`. Required: `:revision`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec update(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def update(%Client{} = client, flow_id, params) do
    p = Wire.params!(params, [:revision, :name, :trigger, :reentry, :reentry_days, :segment_id, :audience, :steps])
    Wire.require!(p, [:revision])

    body =
      Wire.pick(p, [
        {"revision", :revision},
        {"name", :name},
        {"trigger", :trigger},
        {"reentry", :reentry},
        {"reentry_days", :reentry_days},
        {"segment_id", :segment_id},
        {"audience", :audience},
        {"steps", :steps}
      ])

    client |> Transport.submit(:patch, "/flows/#{Wire.encode(flow_id)}", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Copy a flow, off.
  """
  @spec duplicate(Client.t(), String.t()) :: Prawnwire.result(term())
  def duplicate(%Client{} = client, flow_id) do
    client |> Transport.submit(:post, "/flows/#{Wire.encode(flow_id)}/duplicate") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Turn a flow on.
  """
  @spec turn_on(Client.t(), String.t()) :: Prawnwire.result(term())
  def turn_on(%Client{} = client, flow_id) do
    client |> Transport.submit(:post, "/flows/#{Wire.encode(flow_id)}/turn-on") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Turn a flow off.
  """
  @spec turn_off(Client.t(), String.t()) :: Prawnwire.result(term())
  def turn_off(%Client{} = client, flow_id) do
    client |> Transport.submit(:post, "/flows/#{Wire.encode(flow_id)}/turn-off") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Pause a flow, keeping every run where it is.
  """
  @spec pause(Client.t(), String.t()) :: Prawnwire.result(term())
  def pause(%Client{} = client, flow_id) do
    client |> Transport.submit(:post, "/flows/#{Wire.encode(flow_id)}/pause") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Resume a paused flow.
  """
  @spec resume(Client.t(), String.t()) :: Prawnwire.result(term())
  def resume(%Client{} = client, flow_id) do
    client |> Transport.submit(:post, "/flows/#{Wire.encode(flow_id)}/resume") |> Transport.map(&Wire.data/1)
  end

  @doc """
  End every run of a flow.
  """
  @spec stop(Client.t(), String.t()) :: Prawnwire.result(term())
  def stop(%Client{} = client, flow_id) do
    client |> Transport.submit(:post, "/flows/#{Wire.encode(flow_id)}/stop") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Add contacts who already match.

  Keys: `:scope`, `:dry_run`. Required: `:scope`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec backfill(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def backfill(%Client{} = client, flow_id, params) do
    p = Wire.params!(params, [:scope, :dry_run])
    Wire.require!(p, [:scope])
    body = Wire.pick(p, [{"scope", :scope}, {"dry_run", :dry_run}])
    client |> Transport.submit(:post, "/flows/#{Wire.encode(flow_id)}/backfill", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Runs, each step's results and each split test's lanes.
  """
  @spec report(Client.t(), String.t()) :: Prawnwire.result(term())
  def report(%Client{} = client, flow_id) do
    client |> Transport.fetch("/flows/#{Wire.encode(flow_id)}/report") |> Transport.map(&Wire.data/1)
  end
end
