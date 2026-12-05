defmodule Markup.Djot do
  @moduledoc """
  [Djot](https://djot.net) for `Markup`, backed by the Rust
  [jotdown](https://github.com/hellux/jotdown) crate.

  Add `{:markup_djot, "~> 0.1"}` to your deps and use the `Markup` API with
  `language: :djot` (you can leave that off if it's the only language installed).

  ## Examples

      iex> Markup.to_html("Hello *world*!", language: :djot)
      {:ok, "<p>Hello <strong>world</strong>!</p>\\n"}

      iex> Markup.to_html!("Hello", language: :djot, render: [renderer: :minified])
      "<p>Hello</p>"

      iex> {:ok, doc} = Markup.parse_document("Hello *world*", language: :djot)
      iex> doc.nodes
      [%Markup.Djot.Paragraph{nodes: [%Markup.Djot.Text{literal: "Hello "}, %Markup.Djot.Strong{nodes: [%Markup.Djot.Text{literal: "world"}]}]}]
      iex> doc[:text] |> Enum.map(& &1.literal)
      ["Hello ", "world"]

      iex> Markup.safe_html("<script>x</script><b onclick=\\"y\\">hi</b>", language: :djot)
      "<b>hi</b>"

      iex> Markup.safe_html("<a>&</a>", sanitize: nil, escape: true, language: :djot)
      "&lt;a&gt;&amp;&lt;/a&gt;"

      iex> Markup.safe_html("<pre>A{b}</pre>", sanitize: nil, heex: true, language: :djot)
      "<pre>A&lbrace;b&rbrace;</pre>"

      iex> doc = Markup.parse_document!("Hello *world*", language: :djot)
      iex> doc[Markup.Djot.Strong]
      [%Markup.Djot.Strong{nodes: [%Markup.Djot.Text{literal: "world"}]}]

      iex> import Markup.Sigil
      iex> ~MU"*a*"djotHTML
      "<p><strong>a</strong></p>\\n"

  ## Options

  #{NimbleOptions.docs(Markup.Djot.Options.schema())}

  ## Code block decorators

  Block attributes on a code block control highlighting and are never rendered:

      {theme=github_dark pre_class="a b" highlight_lines="1,3-5" highlight_lines_style="background: #ff0" highlight_lines_class=hl include_highlights=true}
      ``` elixir
      IO.puts("hi")
      ```

  Without `syntax_highlight:`, `pre_class` becomes a class on `<pre>` and the
  other decorators are ignored.

  ## HEEx

  With `Markup.to_heex/2` or `~MU"..."djotHEEX`, HEEx tags (`<.link>`,
  `<Mod.fun>`, `<:slot>`), `{@expr}` expressions and `<%= %>` blocks are
  recognized outside code; djot attribute syntax like `{.class}` is left alone.
  Explicit `` `...`{=heex} `` and ```` ```=heex ```` raw blocks also work.

  ## Streaming

  `Markup.stream/2` flattens sections so each heading streams as its own block.

      iex> ["# Hel", "lo\\n\\nPara"]
      ...> |> Markup.stream(language: :djot)
      ...> |> Enum.map(fn {id, doc} -> {id, Markup.to_html!(doc)} end)
      [{0, "<h1 id=\\"Hel\\">Hel</h1>\\n"}, {0, "<h1 id=\\"Hello\\">Hello</h1>\\n"}, {1, "<p>Para</p>\\n"}]
  """

  @behaviour Markup.Language

  alias Markup.Djot.{Highlight, Native}
  alias Markup.Document

  @impl true
  def id, do: :djot

  @impl true
  def node_namespace, do: Markup.Djot

  @impl true
  def formats, do: [:html]

  @impl true
  def options_schema, do: Markup.Djot.Options.schema()

  @impl true
  def merge_option(:syntax_highlight, _current, nil), do: nil

  def merge_option(:syntax_highlight, current, value) when is_list(value) do
    current = current || []
    opts = Keyword.merge(Keyword.get(current, :opts, []), Keyword.get(value, :opts, []))
    current |> Keyword.merge(value) |> Keyword.put(:opts, opts)
  end

  def merge_option(:render, current, value), do: Keyword.merge(current || [], value)
  def merge_option(_key, _current, value), do: value

  @impl true
  def parse(source, _doc), do: {:ok, Native.parse(source)}

  @impl true
  def stream_blocks(buffer, _doc), do: {:ok, buffer |> Native.parse() |> flatten_sections()}

  @impl true
  def render(%Document{} = doc, :html, %{heex: heex?}) do
    with {:ok, doc} <- Highlight.apply(doc, heex?) do
      native(Native.nodes_to_html(doc.nodes, native_options(doc, heex?)))
    end
  end

  @impl true
  def render_source(source, doc, :html, ctx) do
    if Document.get_option(doc, :syntax_highlight) == nil,
      do: native(Native.source_to_html(source, native_options(doc, ctx.heex))),
      else: Markup.render(doc, :html, ctx)
  end

  @impl true
  def heex_prepare(%Document{source: source} = doc) when is_binary(source),
    do: %{doc | source: Markup.Djot.HEEx.Preprocessor.rewrite(source)}

  def heex_prepare(doc), do: doc

  @impl true
  @doc """
  The default `:sanitize` options: MDEx's allowlists, extended so djot's own sections,
  footnotes, task lists and alignment survive sanitizing:

  ```elixir
  #{inspect(Markup.Djot.Options.default_sanitize_options(), pretty: true, limit: :infinity, printable_limit: :infinity)}
  ```
  """
  def default_sanitize_options, do: Markup.Djot.Options.default_sanitize_options()

  @impl true
  def safe_html(html, sanitize, escape), do: Native.safe_html(html, sanitize, escape)

  defp native({:ok, html}), do: {:ok, html}

  defp native({:error, reason}),
    do:
      {:error,
       %Markup.Djot.Error{reason: reason, message: "djot render failed: #{inspect(reason)}"}}

  defp native_options(doc, heex?) do
    render = Document.get_option(doc, :render, [])

    %{
      renderer: Keyword.get(render, :renderer, :default),
      indent_string: Keyword.get(render, :indent_string, "\t"),
      indent_initial_level: Keyword.get(render, :indent_initial_level, 0),
      heex: heex?,
      sanitize:
        doc |> Document.get_option(:sanitize) |> Markup.Sanitize.prepare() |> sanitize_map()
    }
  end

  defp sanitize_map(nil), do: nil
  defp sanitize_map(kw), do: Map.new(kw)

  @doc false
  # Sections become their children, the heading carrying the section's attributes.
  def flatten_sections(nodes) do
    Enum.flat_map(nodes, fn
      %Markup.Djot.Section{} = section ->
        {children, _} =
          Enum.map_reduce(section.nodes, false, fn
            %Markup.Djot.Heading{has_section: true} = h, false ->
              {%{h | has_section: false, attributes: section.attributes ++ h.attributes}, true}

            node, done? ->
              {node, done?}
          end)

        flatten_sections(children)

      node ->
        [node]
    end)
  end
end
