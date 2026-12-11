defmodule Prawnwire.Domains do
  @moduledoc """
  The organization's mail domains. Needs the `domains:read` scope.
  """

  alias Prawnwire.{Client, Transport}

  @doc "The domains: `{:ok, [%{domain:, status:, verified_at:, created_at:}]}`."
  @spec list(Client.t()) :: Prawnwire.result([map()])
  def list(%Client{} = client), do: client |> Transport.fetch("/domains") |> Transport.map(& &1.data)
end

defmodule Prawnwire.Members do
  @moduledoc """
  The organization's members. Needs the `members:read` scope.
  """

  alias Prawnwire.{Client, Transport}

  @doc "The members: `{:ok, [%{email:, name:, role:, joined_at:}]}`."
  @spec list(Client.t()) :: Prawnwire.result([map()])
  def list(%Client{} = client), do: client |> Transport.fetch("/members") |> Transport.map(& &1.data)
end

defmodule Prawnwire.Plans do
  @moduledoc """
  The public plans and newsletter tiers. Needs no scope.
  """

  alias Prawnwire.{Client, Transport}

  @doc """
  The plans: `{:ok, %{plans: [...], newsletter_tiers: [...], newsletter_larger_volumes: %{contact_sales:,
  above_contacts:}}}`.
  """
  @spec list(Client.t()) :: Prawnwire.result(map())
  def list(%Client{} = client) do
    client |> Transport.fetch("/plans") |> Transport.map(&(&1 |> Map.put(:plans, &1.data) |> Map.delete(:data)))
  end
end

defmodule Prawnwire.Lists do
  @moduledoc """
  The newsletter lists of the organization.
  """

  alias Prawnwire.{Client, Transport}

  @doc "The lists: `{:ok, [%{id:, name:, double_opt_in:, member_count:, created_at:}]}`."
  @spec list(Client.t()) :: Prawnwire.result([map()])
  def list(%Client{} = client), do: client |> Transport.fetch("/lists") |> Transport.map(& &1.data)
end

defmodule Prawnwire.Fields do
  @moduledoc """
  The custom contact fields of the organization.
  """

  alias Prawnwire.{Client, Transport}

  @doc "The fields: `{:ok, [%{key:, label:, type:}]}`."
  @spec list(Client.t()) :: Prawnwire.result([map()])
  def list(%Client{} = client), do: client |> Transport.fetch("/fields") |> Transport.map(& &1.data)
end

defmodule Prawnwire.Tags do
  @moduledoc """
  The tags in use on contacts, with their counts.
  """

  alias Prawnwire.{Client, Transport}

  @doc "The tags: `{:ok, [%{tag:, count:}]}`."
  @spec list(Client.t()) :: Prawnwire.result([map()])
  def list(%Client{} = client), do: client |> Transport.fetch("/tags") |> Transport.map(& &1.data)
end
