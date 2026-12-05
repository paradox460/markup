defmodule Markup.Markdown.MixProject do
  use Mix.Project

  @source_url "https://github.com/paradox460/markup"
  @version "0.1.0"

  def project do
    [
      app: :markup_markdown,
      version: @version,
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      source_url: @source_url,
      homepage_url: @source_url,
      name: "Markup.Markdown",
      description: "CommonMark/GFM Markdown (comrak) for Markup",
      deps: deps(),
      docs: docs(),
      package: package()
    ]
  end

  def application do
    [env: [markup_languages: [Markup.Markdown]]]
  end

  def package do
    [
      maintainers: ["Jeff Sandberg"],
      licenses: ["MIT"],
      links: %{
        GitHub: @source_url,
        Changelog: "#{@source_url}/blob/markup_markdown-v#{@version}/markup_markdown/CHANGELOG.md"
      },
      files: ~w[lib mix.exs README.md CHANGELOG.md LICENSE]
    ]
  end

  defp deps do
    # quokka:sort
    [
      markup_dep(),
      {:ex_doc, "~> 0.40", only: :dev, runtime: false},
      {:mdex_native, "~> 0.3.6"},
      {:nimble_options, "~> 1.1"},
      {:phoenix_live_view, "~> 1.2", optional: true},
      {:quokka, "~> 2.13", only: [:dev, :test], runtime: false}
    ]
  end

  defp markup_dep do
    if System.get_env("MARKUP_HEX") in ~w[1 true],
      do: {:markup, "~> 0.1.0"},
      else: {:markup, path: "../core"}
  end

  defp docs do
    [
      main: "readme",
      extras: ["README.md", "CHANGELOG.md"],
      source_ref: "markup_markdown-v#{@version}",
      source_url: @source_url,
      source_url_pattern:
        "#{@source_url}/blob/markup_markdown-v#{@version}/markup_markdown/%{path}#L%{line}"
    ]
  end
end
