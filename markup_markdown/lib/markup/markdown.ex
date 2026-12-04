defmodule Markup.Markdown do
  @moduledoc """
  CommonMark and GitHub Flavored Markdown for `Markup`, parsed and rendered by
  [comrak](https://github.com/kivikakk/comrak) through
  [`mdex_native`](https://hex.pm/packages/mdex_native).

      Markup.to_html!("# Hello", language: :markdown)
      #=> "<h1>Hello</h1>\\n"

      doc = Markup.parse_document!("# Hello", language: :markdown)
      doc[:heading]
      #=> [%Markup.Markdown.Heading{level: 1, ...}]

      Markup.convert!(doc, :markdown)
      #=> "# Hello\\n"

  It renders to `:html`, `:xml` (CommonMark XML) and `:markdown` (CommonMark).

  Nodes are the `Markup.Markdown.*` structs, one per `MDExNative.Comrak.*`
  struct with the same fields (`Markup.Markdown.Heading`, `Markup.Markdown.Text`,
  ...). Bare-atom selectors resolve under `Markup.Markdown` (`:code_block` is
  `Markup.Markdown.CodeBlock`).

  ## Options

  #{NimbleOptions.docs(Markup.Markdown.Options.schema())}

  `:sanitize` (see `Markup.Sanitize`) defaults to MDEx's allowlists; see
  `default_sanitize_options/0`.

  ## Syntax highlighting

  The highlighter is compiled into `mdex_native`, and you pick it in config:

      config :mdex_native, syntax_highlighter: :lumis   # or :syntect

  Then you turn it on per render with `syntax_highlight: [engine: :lumis]` (Lumis also
  needs a `lumis_wasm_*` parser package per language). Without the config,
  highlighting returns `{:error, %MDExNative.SyntaxHighlightError{}}`.

  ## HEEx

  `Markup.to_heex/2` and `~MU"..."markdownHEEX` enable
  `extension: [phoenix_heex: true]` and `render: [unsafe: true]`, so HEEx
  components (`<.link>`) and expressions (`{@name}`) pass through. Braces in
  code are escaped so HEEx reads them as text.
  """

  @behaviour Markup.Language

  alias Markup.Document
  alias Markup.Markdown.{Converter, Options}
  alias MDExNative.Comrak

  @default_lumis_formatter {:html_inline, theme: "onedark"}

  @impl true
  def id, do: :markdown

  @impl true
  def node_namespace, do: Markup.Markdown

  @impl true
  def formats, do: [:html, :xml, :markdown]

  @impl true
  def options_schema, do: Options.schema()

  @impl true
  @doc """
  The default `:sanitize` options, from `MDEx.Document.default_sanitize_options/0`:

  ```elixir
  #{inspect(Options.default_sanitize(), pretty: true, limit: :infinity, printable_limit: :infinity)}
  ```
  """
  def default_sanitize_options, do: Options.default_sanitize()

  @impl true
  def parse(source, doc) do
    with {:ok, %Comrak.Document{nodes: nodes}} <-
           Comrak.parse_document(source, native_opts(doc)) do
      {:ok, Converter.to_markup(nodes)}
    end
  end

  @impl true
  def render(doc, format, ctx) do
    comrak = Converter.to_comrak(doc.nodes)
    opts = native_opts(doc)

    case format do
      :html -> comrak |> Comrak.document_to_html(opts) |> heex(ctx)
      :xml -> Comrak.document_to_xml(comrak, opts)
      :markdown -> Comrak.document_to_commonmark(comrak, opts)
    end
  end

  @impl true
  def render_source(source, doc, format, ctx) do
    case format do
      _ when ctx.heex -> Markup.render(doc, format, ctx)
      :html -> Comrak.markdown_to_html(source, native_opts(doc))
      :xml -> Comrak.markdown_to_xml(source, native_opts(doc))
      :markdown -> Markup.render(doc, format, ctx)
    end
  end

  @impl true
  def heex_prepare(doc),
    do: Document.put_options(doc, extension: [phoenix_heex: true], render: [unsafe: true])

  @impl true
  def safe_html(html, sanitize, escape) do
    {:ok,
     MDExNative.Ammonia.safe_html(html,
       sanitize: sanitize && Map.to_list(sanitize),
       escape_content: escape,
       escape_curly_braces_in_code: false
     )}
  end

  # With phoenix_heex comrak writes HEEx through; braces left in code (e.g.
  # highlighted blocks) would be read as expressions, so escape them.
  defp heex({:ok, html}, %{heex: true}),
    do:
      {:ok, MDExNative.Ammonia.safe_html(html, sanitize: nil, escape_curly_braces_in_code: true)}

  defp heex(result, _ctx), do: result

  @doc false
  # Options for `MDExNative.Comrak`; `options!/1` there turns the keyword lists
  # into the maps the NIF reads.
  @spec native_opts(Document.t()) :: keyword()
  def native_opts(doc) do
    [
      extension: Document.get_option(doc, :extension),
      parse: Document.get_option(doc, :parse),
      render: Document.get_option(doc, :render),
      syntax_highlight: syntax_highlight(Document.get_option(doc, :syntax_highlight)),
      sanitize: Markup.Sanitize.prepare(Document.get_option(doc, :sanitize)),
      budget: Document.get_option(doc, :budget)
    ]
  end

  # Adapted from MDEx.Document: the Lumis default formatter, and the legacy
  # top-level `:formatter` key.
  defp syntax_highlight(nil), do: nil
  defp syntax_highlight(false), do: nil

  defp syntax_highlight(options) do
    {formatter, options} = Keyword.pop(options, :formatter)
    {engine, options} = Keyword.pop(options, :engine, :lumis)
    {opts, options} = Keyword.pop(options, :opts)

    opts =
      case engine do
        :lumis ->
          opts = opts || [formatter: @default_lumis_formatter]
          if formatter, do: Keyword.put(opts, :formatter, lumis_formatter(formatter)), else: opts

        :syntect when is_nil(formatter) ->
          opts || []

        :syntect ->
          raise ArgumentError,
                "legacy :formatter syntax is only supported with syntax_highlight engine :lumis"
      end

    [engine: engine, opts: opts] ++ Keyword.take(options, [:inline_code])
  end

  defp lumis_formatter(:html_inline), do: @default_lumis_formatter

  defp lumis_formatter({:html_inline, options}) when is_list(options) do
    {:html_inline, defaults} = @default_lumis_formatter
    {:html_inline, Keyword.merge(defaults, options)}
  end

  defp lumis_formatter(formatter), do: formatter
end
