defmodule Markup.Carve.Renderer do
  @moduledoc false

  alias Markup.Carve.{AST, Error, Native}
  alias Markup.Document

  @type target :: :html | :markdown | :plain_text | :ansi | :carve

  @doc false
  # The fast path, where carve-rs renders the source directly. It falls back to the
  # tree path (pipeline included) when an Elixir-side transform is needed.
  @spec render_source(String.t(), Document.t(), target(), Markup.Language.render_ctx()) ::
          {:ok, String.t()} | {:error, Exception.t()}
  def render_source(source, doc, target, ctx) do
    if fast_path?(source, doc, target, ctx.heex) do
      with {:ok, out} <- native(Native.render_source(source, target, native_options(doc))) do
        post_process(out, doc, target, false, %{})
      end
    else
      Markup.render(doc, target, ctx)
    end
  end

  # Any Elixir-side transform of the tree must also disable this path.
  defp fast_path?(source, doc, target, heex?) do
    not heex? and
      (target != :html or
         (Document.get_option(doc, :syntax_highlight) == nil and
            not Markup.Carve.SyntaxHighlight.decorated?(source)))
  end

  @doc false
  # Tree path for a document whose pipeline has already run.
  @spec render(Document.t(), target(), boolean()) :: {:ok, String.t()} | {:error, Exception.t()}
  def render(%Document{} = doc, target, heex?) do
    with :ok <- check_raw(doc, target),
         {:ok, doc} <- highlight(doc, target, heex?),
         {:ok, json, raws} <- AST.encode(doc.nodes, target, heex?),
         {:ok, out} <- native(Native.render_json(json, target, native_options(doc))) do
      post_process(out, doc, target, heex?, raws)
    end
  end

  defp highlight(doc, :html, heex?), do: Markup.Carve.SyntaxHighlight.apply(doc, heex?)
  defp highlight(doc, _target, _heex?), do: {:ok, doc}

  # Markup.Carve.Raw skips carve-rs, so a restricting profile never sees it.
  # Checked before highlighting, whose own Markup.Carve.Raw output is trusted.
  defp check_raw(doc, :html) do
    render = Document.get_option(doc, :render)

    gated? =
      not Keyword.fetch!(render, :allow_raw) and Keyword.fetch!(render, :profile) != :full

    if gated? and Enum.any?(doc, &match?(%Markup.Carve.Raw{}, &1)) do
      {:error,
       %Error{
         reason: :raw_not_allowed,
         message:
           "Markup.Carve.Raw is not rendered under a restricting profile: set; pass render: [allow_raw: true] if every plugin emitting it is trusted"
       }}
    else
      :ok
    end
  end

  defp check_raw(_doc, _target), do: :ok

  defp post_process(html, doc, :html, heex?, raws) do
    html = if heex?, do: Markup.Sanitize.escape_html_braces(html), else: html

    sanitize(
      AST.restore(html, raws),
      Markup.Sanitize.prepare(Document.get_option(doc, :sanitize))
    )
  end

  defp post_process(out, _doc, _target, _heex?, _raws), do: {:ok, out}

  # `kw` is already merged over the defaults and validated by Markup.Document.
  defp sanitize(html, nil), do: {:ok, html}

  defp sanitize(html, kw) do
    case Native.safe_html(html, Map.new(kw), false) do
      {:ok, html} ->
        {:ok, html}

      {:error, reason} ->
        {:error, %Error{reason: reason, message: "sanitize failed: #{reason}"}}
    end
  end

  defp native({:ok, out}), do: {:ok, out}
  defp native({:error, reason}), do: {:error, Error.native(reason)}

  @doc false
  # Exactly the NIF's CarveOptionsEx keys.
  @spec native_options(Document.t()) :: map()
  def native_options(doc) do
    parse = Document.get_option(doc, :parse)
    render = Document.get_option(doc, :render)

    %{
      extensions: Markup.Carve.Extensions.to_native(Document.get_option(doc, :extensions, [])),
      positions: Keyword.fetch!(parse, :positions),
      heading_ids: Keyword.fetch!(parse, :heading_ids),
      raw_html: Keyword.fetch!(render, :raw_html),
      profile: Keyword.fetch!(render, :profile),
      mode: Keyword.fetch!(render, :mode),
      sections: Keyword.fetch!(render, :sections),
      source_lines: Keyword.fetch!(render, :source_lines),
      mention_url: Keyword.fetch!(render, :mention_url),
      tag_url: Keyword.fetch!(render, :tag_url),
      symbols: Map.to_list(Keyword.fetch!(render, :symbols)),
      smart_typography: Keyword.fetch!(render, :smart_typography),
      soft_break: Keyword.fetch!(render, :soft_break),
      heading_shift: Keyword.fetch!(render, :heading_shift),
      align_tables: Keyword.fetch!(render, :align_tables)
    }
  end
end
