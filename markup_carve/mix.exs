defmodule Markup.Carve.MixProject do
  use Mix.Project

  @source_url "https://github.com/paradox460/markup"
  @version "0.1.1"
  @dev? String.ends_with?(@version, "-dev")
  @force_build? System.get_env("MARKUP_CARVE_BUILD") in ~w[1 true]

  def project do
    [
      app: :markup_carve,
      version: @version,
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      source_url: @source_url,
      homepage_url: @source_url,
      name: "Markup.Carve",
      description: "Carve for Markup: a Carve markup parser and renderer backed by carve-rs",
      deps: deps(),
      docs: docs(),
      package: package()
    ]
  end

  def package do
    [
      maintainers: ["Jeff Sandberg"],
      licenses: ["MIT"],
      links: %{
        GitHub: @source_url,
        Changelog: "#{@source_url}/blob/markup_carve-v#{@version}/markup_carve/CHANGELOG.md",
        Carve: "https://markup-carve.github.io/carve/"
      },
      files: ~w[
        lib
        native/markup_carve_nif/src
        native/markup_carve_nif/.cargo
        native/markup_carve_nif/Cargo.*
        checksum-*.exs
        mix.exs
        README.md
        CHANGELOG.md
        LICENSE
      ]
    ]
  end

  def application do
    [env: [markup_languages: [Markup.Carve]]]
  end

  defp deps do
    # quokka:sort
    [
      markup_dep(),
      {:ex_doc, "~> 0.40", only: :dev, runtime: false},
      {:lumis, "~> 0.10", optional: true},
      {:lumis_wasm_elixir, "~> 0.26", only: :test},
      {:nimble_options, "~> 1.1"},
      {:phoenix_live_view, "~> 1.2", optional: true},
      {:quokka, "~> 2.13", only: [:dev, :test], runtime: false},
      {:rustler, "~> 0.38", optional: not (@dev? or @force_build?)},
      {:rustler_precompiled, "~> 0.10"}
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
      source_ref: "markup_carve-v#{@version}",
      source_url: @source_url,
      source_url_pattern:
        "#{@source_url}/blob/markup_carve-v#{@version}/markup_carve/%{path}#L%{line}"
    ]
  end
end
