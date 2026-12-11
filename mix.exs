defmodule Prawnwire.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/prawnwire/prawnwire-elixir"

  def project do
    [
      app: :prawnwire,
      version: @version,
      elixir: "~> 1.15",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      name: "Prawnwire",
      description: "The official Elixir client for the Prawnwire email send API.",
      source_url: @source_url,
      package: package(),
      docs: docs()
    ]
  end

  def application do
    [extra_applications: [:logger, :crypto]]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_env), do: ["lib"]

  defp deps do
    [
      {:req, "~> 0.5"},
      {:jason, "~> 1.4"},
      {:swoosh, "~> 1.17", optional: true},
      {:bandit, "~> 1.5", only: :test},
      {:plug, "~> 1.16", only: :test},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false}
    ]
  end

  defp package do
    [
      name: "prawnwire",
      maintainers: ["Prawnwire"],
      licenses: ["MIT"],
      links: %{
        "GitHub" => @source_url,
        "Changelog" => "#{@source_url}/blob/main/CHANGELOG.md",
        "Prawnwire" => "https://prawnwire.com"
      },
      files: ~w(lib mix.exs README.md CHANGELOG.md LICENSE .formatter.exs)
    ]
  end

  defp docs do
    [
      main: "readme",
      source_ref: "v#{@version}",
      extras: ["README.md", "CHANGELOG.md"],
      groups_for_modules: [
        Client: [Prawnwire, Prawnwire.Client, Prawnwire.Error],
        Email: [Prawnwire.Emails, Prawnwire.Suppressions, Prawnwire.Domains, Prawnwire.Members],
        Newsletter: [
          Prawnwire.Contacts,
          Prawnwire.Lists,
          Prawnwire.Fields,
          Prawnwire.Tags,
          Prawnwire.Hooks,
          Prawnwire.Plans
        ],
        "Agent mailboxes": [
          Prawnwire.AgentMailboxes,
          Prawnwire.AgentMailboxes.Messages,
          Prawnwire.AgentMailboxes.Threads,
          Prawnwire.AgentWebhooks
        ],
        Webhooks: [Prawnwire.Webhooks],
        Swoosh: [Swoosh.Adapters.Prawnwire]
      ]
    ]
  end
end
