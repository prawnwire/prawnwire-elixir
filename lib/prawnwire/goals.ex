defmodule Prawnwire.Goals do
  @moduledoc """
  Goals a campaign is measured against.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  Goals.
  """
  @spec list(Client.t()) :: Prawnwire.result(term())
  def list(%Client{} = client) do
    client |> Transport.fetch("/goals") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Create a goal.

  Keys: `:name`, `:segment_id`, `:rule`, `:window_days`. Required: `:name`, `:rule`, `:window_days`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params) do
    p = Wire.params!(params, [:name, :segment_id, :rule, :window_days])
    Wire.require!(p, [:name, :rule, :window_days])
    body = Wire.pick(p, [{"name", :name}, {"segment_id", :segment_id}, {"rule", :rule}, {"window_days", :window_days}])
    client |> Transport.submit(:post, "/goals", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Change a goal.

  Keys: `:name`, `:segment_id`, `:rule`, `:window_days`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec update(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def update(%Client{} = client, goal_id, params \\ %{}) do
    p = Wire.params!(params, [:name, :segment_id, :rule, :window_days])
    body = Wire.pick(p, [{"name", :name}, {"segment_id", :segment_id}, {"rule", :rule}, {"window_days", :window_days}])
    client |> Transport.submit(:patch, "/goals/#{Wire.encode(goal_id)}", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Delete a goal.
  """
  @spec delete(Client.t(), String.t()) :: Prawnwire.result(term())
  def delete(%Client{} = client, goal_id) do
    client |> Transport.submit(:delete, "/goals/#{Wire.encode(goal_id)}") |> Transport.map(&Wire.data/1)
  end
end
