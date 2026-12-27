defmodule Prawnwire.Campaigns do
  @moduledoc """
  Newsletter campaigns.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  List campaigns, newest first.

  Options: `:limit`, `:offset`.
  """
  @spec list(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def list(%Client{} = client, params \\ %{}) do
    p = Wire.params!(params, [:limit, :offset])

    client
    |> Transport.fetch("/campaigns", [{"limit", p[:limit]}, {"offset", p[:offset]}])
    |> Transport.map(&Wire.data/1)
  end

  @doc """
  Create a draft.

  Keys: `:list_id`, `:segment_id`, `:template_id`, `:subject`, `:from_label`, `:from_name`, `:reply_to`, `:link_tracking`, `:open_tracking`, `:send_timing`, `:send_local_minute`, `:blocks`, `:markup`, `:html`, `:text`. Required: `:list_id`, `:subject`, `:from_label`, `:from_name`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec create(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def create(%Client{} = client, params) do
    p =
      Wire.params!(params, [
        :list_id,
        :segment_id,
        :template_id,
        :subject,
        :from_label,
        :from_name,
        :reply_to,
        :link_tracking,
        :open_tracking,
        :send_timing,
        :send_local_minute,
        :blocks,
        :markup,
        :html,
        :text
      ])

    Wire.require!(p, [:list_id, :subject, :from_label, :from_name])

    body =
      Wire.pick(p, [
        {"list_id", :list_id},
        {"segment_id", :segment_id},
        {"template_id", :template_id},
        {"subject", :subject},
        {"from_label", :from_label},
        {"from_name", :from_name},
        {"reply_to", :reply_to},
        {"link_tracking", :link_tracking},
        {"open_tracking", :open_tracking},
        {"send_timing", :send_timing},
        {"send_local_minute", :send_local_minute},
        {"blocks", :blocks},
        {"markup", :markup},
        {"html", :html},
        {"text", :text}
      ])

    client |> Transport.submit(:post, "/campaigns", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  A campaign with its body.
  """
  @spec get(Client.t(), String.t()) :: Prawnwire.result(term())
  def get(%Client{} = client, campaign_id) do
    client |> Transport.fetch("/campaigns/#{Wire.encode(campaign_id)}") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Edit a draft, naming the revision it edits.

  Keys: `:revision`, `:list_id`, `:segment_id`, `:template_id`, `:subject`, `:from_label`, `:from_name`, `:reply_to`, `:link_tracking`, `:open_tracking`, `:send_timing`, `:send_local_minute`, `:blocks`, `:markup`, `:html`, `:text`. Required: `:revision`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec update(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def update(%Client{} = client, campaign_id, params) do
    p =
      Wire.params!(params, [
        :revision,
        :list_id,
        :segment_id,
        :template_id,
        :subject,
        :from_label,
        :from_name,
        :reply_to,
        :link_tracking,
        :open_tracking,
        :send_timing,
        :send_local_minute,
        :blocks,
        :markup,
        :html,
        :text
      ])

    Wire.require!(p, [:revision])

    body =
      Wire.pick(p, [
        {"revision", :revision},
        {"list_id", :list_id},
        {"segment_id", :segment_id},
        {"template_id", :template_id},
        {"subject", :subject},
        {"from_label", :from_label},
        {"from_name", :from_name},
        {"reply_to", :reply_to},
        {"link_tracking", :link_tracking},
        {"open_tracking", :open_tracking},
        {"send_timing", :send_timing},
        {"send_local_minute", :send_local_minute},
        {"blocks", :blocks},
        {"markup", :markup},
        {"html", :html},
        {"text", :text}
      ])

    client |> Transport.submit(:patch, "/campaigns/#{Wire.encode(campaign_id)}", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Copy a campaign into a new draft.
  """
  @spec duplicate(Client.t(), String.t()) :: Prawnwire.result(term())
  def duplicate(%Client{} = client, campaign_id) do
    client |> Transport.submit(:post, "/campaigns/#{Wire.encode(campaign_id)}/duplicate") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Send a draft to its checks.

  Keys: `:send_at`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec submit(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def submit(%Client{} = client, campaign_id, params \\ %{}) do
    p = Wire.params!(params, [:send_at])
    body = Wire.pick(p, [{"send_at", :send_at}])

    client
    |> Transport.submit(:post, "/campaigns/#{Wire.encode(campaign_id)}/submit", if(body == %{}, do: nil, else: body))
    |> Transport.map(&Wire.data/1)
  end

  @doc """
  Send a draft to its checks, to start at a set time.

  Keys: `:send_at`. Required: `:send_at`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec schedule(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def schedule(%Client{} = client, campaign_id, params) do
    p = Wire.params!(params, [:send_at])
    Wire.require!(p, [:send_at])
    body = Wire.pick(p, [{"send_at", :send_at}])

    client
    |> Transport.submit(:post, "/campaigns/#{Wire.encode(campaign_id)}/schedule", body)
    |> Transport.map(&Wire.data/1)
  end

  @doc """
  Pause a scheduled or sending campaign.
  """
  @spec pause(Client.t(), String.t()) :: Prawnwire.result(term())
  def pause(%Client{} = client, campaign_id) do
    client |> Transport.submit(:post, "/campaigns/#{Wire.encode(campaign_id)}/pause") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Continue a campaign you paused.
  """
  @spec resume(Client.t(), String.t()) :: Prawnwire.result(term())
  def resume(%Client{} = client, campaign_id) do
    client |> Transport.submit(:post, "/campaigns/#{Wire.encode(campaign_id)}/resume") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Stop a campaign for good.
  """
  @spec cancel(Client.t(), String.t()) :: Prawnwire.result(term())
  def cancel(%Client{} = client, campaign_id) do
    client |> Transport.submit(:post, "/campaigns/#{Wire.encode(campaign_id)}/cancel") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Where a campaign stands and how it did.
  """
  @spec report(Client.t(), String.t()) :: Prawnwire.result(term())
  def report(%Client{} = client, campaign_id) do
    client |> Transport.fetch("/campaigns/#{Wire.encode(campaign_id)}/report") |> Transport.map(&Wire.data/1)
  end

  @doc """
  Attach a goal to a campaign before it sends, or detach it.

  Keys: `:goal_id`. Required: `:goal_id`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec attach_goal(Client.t(), String.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def attach_goal(%Client{} = client, campaign_id, params) do
    p = Wire.params!(params, [:goal_id])
    Wire.require!(p, [:goal_id])
    body = Wire.pick(p, [{"goal_id", :goal_id}])

    client
    |> Transport.submit(:post, "/campaigns/#{Wire.encode(campaign_id)}/goal", body)
    |> Transport.map(&Wire.data/1)
  end
end
