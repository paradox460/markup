defmodule Markup.MixProject do
  use Mix.Project

  @source_url "https://github.com/paradox460/markup"
  @version "0.1.0"

  def project do
    [
      app: :markup,
      version: @version,
      elixir: "~> 1.18",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      source_url: @source_url,
      homepage_url: @source_url,
      name: "Markup",
      description:
        "One API for parsing, editing and rendering markup languages (Markdown, Djot, Carve, ...)",
      deps: deps(),
      docs: docs(),
      package: package()
    ]
  end

  def application do
    [extra_applications: [:logger]]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  def package do
    [
      maintainers: ["Jeff Sandberg"],
      licenses: ["MIT"],
      links: %{
        GitHub: @source_url,
        Changelog: "#{@source_url}/blob/markup-v#{@version}/core/CHANGELOG.md"
      },
      files: ~w[lib mix.exs README.md CHANGELOG.md LICENSE]
    ]
  end

  defp deps do
    # quokka:sort
    [
      {:ex_doc, "~> 0.40", only: :dev, runtime: false},
      {:nimble_options, "~> 1.1"},
      {:phoenix_live_view, "~> 1.2", optional: true},
      {:quokka, "~> 2.13", only: [:dev, :test], runtime: false}
    ]
  end

  defp docs do
    [
      main: "readme",
      extras: ["README.md", "CHANGELOG.md"],
      source_ref: "markup-v#{@version}",
      source_url: @source_url,
      source_url_pattern: "#{@source_url}/blob/markup-v#{@version}/core/%{path}#L%{line}"
    ]
  end
end
