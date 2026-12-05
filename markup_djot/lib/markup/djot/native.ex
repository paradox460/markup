defmodule Markup.Djot.Native do
  @moduledoc false

  # RustlerPrecompiled's default targets (0.10 includes aarch64-unknown-linux-musl);
  # keep in sync with the release matrix in .github/release.pkl.
  use RustlerPrecompiled,
    otp_app: :markup_djot,
    crate: "markup_djot_nif",
    base_url:
      "#{Mix.Project.config()[:package][:links][:GitHub]}/releases/download/markup_djot-v#{Mix.Project.config()[:version]}",
    force_build: System.get_env("MARKUP_DJOT_BUILD") in ~w[1 true] || Mix.env() in [:dev, :test],
    mode: if(Mix.env() in [:dev, :test], do: :debug, else: :release),
    version: Mix.Project.config()[:version]

  def parse(_source), do: :erlang.nif_error(:nif_not_loaded)
  def source_to_html(_source, _options), do: :erlang.nif_error(:nif_not_loaded)
  def nodes_to_html(_nodes, _options), do: :erlang.nif_error(:nif_not_loaded)
  def safe_html(_html, _sanitize, _escape), do: :erlang.nif_error(:nif_not_loaded)
  def syntect_highlight(_source, _language, _options), do: :erlang.nif_error(:nif_not_loaded)
  def syntect_themes, do: :erlang.nif_error(:nif_not_loaded)
end
