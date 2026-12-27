defmodule Prawnwire.Newsletters do
  @moduledoc """
  Render, check and test an email before it goes out.
  """

  alias Prawnwire.{Client, Transport, Wire}

  @doc """
  Render an email as one reader gets it.

  Keys: `:campaign_id`, `:template_id`, `:blocks`, `:markup`, `:html`, `:subject`, `:list_id`, `:contact`, `:sample`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec render(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def render(%Client{} = client, params \\ %{}) do
    p =
      Wire.params!(params, [:campaign_id, :template_id, :blocks, :markup, :html, :subject, :list_id, :contact, :sample])

    body =
      Wire.pick(p, [
        {"campaign_id", :campaign_id},
        {"template_id", :template_id},
        {"blocks", :blocks},
        {"markup", :markup},
        {"html", :html},
        {"subject", :subject},
        {"list_id", :list_id},
        {"contact", :contact},
        {"sample", :sample}
      ])

    client |> Transport.submit(:post, "/newsletters/render", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Run the pre-send checks.

  Keys: `:campaign_id`, `:template_id`, `:blocks`, `:markup`, `:html`, `:subject`, `:list_id`, `:kind`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec check(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def check(%Client{} = client, params \\ %{}) do
    p = Wire.params!(params, [:campaign_id, :template_id, :blocks, :markup, :html, :subject, :list_id, :kind])

    body =
      Wire.pick(p, [
        {"campaign_id", :campaign_id},
        {"template_id", :template_id},
        {"blocks", :blocks},
        {"markup", :markup},
        {"html", :html},
        {"subject", :subject},
        {"list_id", :list_id},
        {"kind", :kind}
      ])

    client |> Transport.submit(:post, "/newsletters/check", body) |> Transport.map(&Wire.data/1)
  end

  @doc """
  Send a test copy of a campaign to the team.

  Keys: `:campaign_id`, `:recipients`. Required: `:campaign_id`, `:recipients`. A key you leave out is not sent; a key set to `nil` is sent as `null`.
  """
  @spec test(Client.t(), Prawnwire.params()) :: Prawnwire.result(term())
  def test(%Client{} = client, params) do
    p = Wire.params!(params, [:campaign_id, :recipients])
    Wire.require!(p, [:campaign_id, :recipients])
    body = Wire.pick(p, [{"campaign_id", :campaign_id}, {"recipients", :recipients}])
    client |> Transport.submit(:post, "/newsletters/test", body) |> Transport.map(&Wire.data/1)
  end
end
