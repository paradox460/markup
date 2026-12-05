defmodule Markup.Carve do
  @moduledoc """
  [Carve](https://markup-carve.github.io/carve/) for `Markup`, backed by the Rust
  [carve-rs](https://github.com/markup-carve/carve-rs) engine.

  Adding `{:markup_carve, "~> 0.1"}` to your deps registers the `:carve`
  language with `Markup`:

    * `Markup.to_html/2` and `Markup.convert/3` render source or a
      `Markup.Document` to `:html`, `:markdown`, `:plain_text`, `:ansi` or `:carve`
    * `Markup.parse_document/2` returns a tree of `Markup.Carve.*` nodes
    * carve-rs extensions, profiles and safe mode (see the options below)
    * syntax highlighting with syntect or Lumis, with code block decorators
    * HTML sanitization (ammonia)
    * HEEx components and expressions (`Markup.to_heex/2`, `~MU"..."carveHEEX`)
    * streaming of chunked input (`Markup.stream/2`)
    * linting (`lint/2`)

  ## Examples

      iex> Markup.to_html("Hello *world*!", language: :carve)
      {:ok, "<p>Hello <strong>world</strong>!</p>"}

      iex> Markup.to_html!("# Hi", language: :carve, render: [sections: false])
      "<h1 id=\\"Hi\\">Hi</h1>"

      iex> Markup.to_html("/hi/", language: :carve)
      {:ok, "<p><em>hi</em></p>"}

      iex> {:ok, doc} = Markup.parse_document("Hello *world*", language: :carve)
      iex> doc.nodes
      [%Markup.Carve.Paragraph{nodes: [%Markup.Carve.Text{literal: "Hello "}, %Markup.Carve.Strong{nodes: [%Markup.Carve.Text{literal: "world"}]}]}]

      iex> Markup.convert("/hi/ *there*", :markdown, language: :carve)
      {:ok, "*hi* **there**\\n"}

      iex> Markup.convert("/hi/ *there*", :plain_text, language: :carve)
      {:ok, "hi there\\n"}

  `:carve` output writes canonical Carve 0.2 source. Given source, it runs
  carve-rs's formatter; given a document, it writes the (possibly edited) tree
  back to Carve. Carve 0.2 spells headings with `=`, so Markdown-style `#` headings
  are rewritten:

      iex> Markup.convert("#  Title", :carve, language: :carve)
      {:ok, "= Title\\n"}

  ## Tree

  Nodes are `Markup.Carve.*` structs (see `Markup.Carve.Heading`,
  `Markup.Carve.Paragraph`, …) decoded from carve's 2.0 tree format. Headings
  are top-level blocks; `<section>` wrapping happens at render time
  (`render: [sections: true]`). Bare-atom selectors match a `Markup.Node` kind
  first (so `:strikethrough` finds both `Markup.Carve.Strike` and
  `Markup.Carve.Delete`), and otherwise resolve under `Markup.Carve`:

      iex> doc = Markup.parse_document!("Hello *world*", language: :carve)
      iex> doc[Markup.Carve.Strong]
      [%Markup.Carve.Strong{nodes: [%Markup.Carve.Text{literal: "world"}]}]
      iex> doc[:text] |> Enum.map(& &1.literal)
      ["Hello ", "world"]

  Child lists are `nodes`, text and code content is `literal`, and link and
  image targets are `url`, as in the other languages. carve's JSON calls them
  `children`, `value`, `href` and `src`. A code block's language is `syntax`.
  Extension nodes (`Markup.Carve.BlockExtension`, `Markup.Carve.InlineExtension`)
  keep their `fallback`, which renders when no extension claims them.

  Captions follow carve's tree, which has no separate figure node. A captioned
  block (paragraph, code block, quote, table, figure group) keeps its own type and
  holds a `caption` field, a `Markup.Carve.Caption` whose `nodes` are paragraphs.
  A captioned image is a `Markup.Carve.Paragraph` with `role: "image"`. Both are
  paragraphs, so `doc[:paragraph]` also returns image figures and caption text;
  skip `role: "image"` paragraphs and `Markup.Carve.Caption` contents when you only
  want body text.

  ## Sigil

      iex> import Markup.Sigil
      iex> ~MU"*a*"carveHTML
      "<p><strong>a</strong></p>"

  ## Sanitizing

  `sanitize:` merges over `default_sanitize_options/0`. Plugins build safe
  `Markup.Carve.Raw` nodes with `Markup.safe_html/2`:

      iex> Markup.safe_html("<script>x</script><b onclick=\\"y\\">hi</b>", language: :carve)
      "<b>hi</b>"

      iex> Markup.safe_html("<a>&</a>", language: :carve, sanitize: nil, escape: true)
      "&lt;a&gt;&amp;&lt;/a&gt;"

      iex> Markup.safe_html("<pre>A{b}</pre>", language: :carve, sanitize: nil, heex: true)
      "<pre>A&lbrace;b&rbrace;</pre>"

  ## Streaming

  With `Markup.stream/2` each block renders on its own, so a footnote reference
  only resolves if its definition is in the same block.

      iex> ["# Hel", "lo\\n\\nPara"]
      ...> |> Markup.stream(language: :carve)
      ...> |> Enum.map(fn {id, doc} -> {id, Markup.to_html!(doc, render: [sections: false])} end)
      [{0, "<h1 id=\\"Hel\\">Hel</h1>"}, {0, "<h1 id=\\"Hello\\">Hello</h1>"}, {1, "<p>Para</p>"}]

  ## Code block decorators

  Block attributes on a code block control highlighting and are never rendered:

      {theme=github_dark pre_class="a b" highlight_lines="1,3-5" highlight_lines_style="background: #ff0" highlight_lines_class=hl include_highlights=true}
      ```elixir
      IO.puts("hi")
      ```

  Without `syntax_highlight:`, `pre_class` becomes a class on the code block and
  the other decorators are ignored.

  ## HEEx

  HEEx tags (`<.link>`, `<Mod.fun>`, `<:slot>`), `{@expr}` expressions and
  `<%= %>` blocks are recognized outside code; Carve brace syntax like
  `{.class}`, `[Tab]{kbd}`, `{^sup^}` or a block attribute line (`{loose}`) is
  left alone, so write `{@name}` rather than a bare `{name}` alone on a line.
  Explicit `` `...`{=heex} `` and ```` ```=heex ```` raw blocks also work.

  Braces in the rendered HTML (text, code, attributes, raw `html`) become
  `&lbrace;`/`&rbrace;`, except inside `<script>` and `<style>`.

  ## Private keys

  `Markup.Carve.Raw` is written verbatim, so while rendering for HEEx (private
  `:heex`), build its HTML with `Markup.safe_html(html, language: :carve, heex: true)`.

  ## Options

  #{NimbleOptions.docs(Markup.Carve.Options.schema())}
  """

  @behaviour Markup.Language

  alias Markup.Carve.{AST, Error, Extensions, Native, Options, Renderer}
  alias Markup.Document

  @impl true
  def id, do: :carve

  @impl true
  def node_namespace, do: Markup.Carve

  @impl true
  def formats, do: [:html, :markdown, :plain_text, :ansi, :carve]

  @impl true
  def options_schema, do: Options.schema()

  @impl true
  def merge_option(:extensions, current, value) when is_list(value),
    do: Extensions.merge(current || [], Extensions.validate!(value))

  def merge_option(:syntax_highlight, _current, nil), do: nil

  def merge_option(:syntax_highlight, current, value) when is_list(value) do
    current = current || []
    opts = Keyword.merge(Keyword.get(current, :opts, []), Keyword.get(value, :opts, []))
    current |> Keyword.merge(value) |> Keyword.put(:opts, opts)
  end

  def merge_option(key, current, value) when key in [:parse, :render] and is_list(value),
    do: Keyword.merge(current || [], value)

  def merge_option(key, _current, value),
    do: raise(ArgumentError, "invalid value for option #{inspect(key)}: #{inspect(value)}")

  @impl true
  def parse(source, doc) do
    with {:ok, json} <- Native.parse(source, Renderer.native_options(doc)),
         {:ok, nodes} <- AST.decode(json) do
      {:ok, nodes}
    else
      {:error, %Error{} = e} -> {:error, e}
      {:error, reason} -> {:error, Error.native(reason)}
    end
  end

  @impl true
  def render(%Document{} = doc, format, ctx), do: Renderer.render(doc, format, ctx.heex)

  @impl true
  def render_source(source, doc, format, ctx),
    do: Renderer.render_source(source, doc, format, ctx)

  @impl true
  @doc """
  The default `:sanitize` options: MDEx's allowlists, extended so the markup carve-rs
  generates survives sanitizing: sections, footnotes, task lists, alignment, figures,
  admonitions, and the `#id` and `.class` of block attribute lines:

  ```elixir
  #{inspect(Options.default_sanitize_options(), pretty: true, limit: :infinity, printable_limit: :infinity)}
  ```
  """
  def default_sanitize_options, do: Options.default_sanitize_options()

  @impl true
  def safe_html(html, sanitize, escape), do: Native.safe_html(html, sanitize, escape)

  @impl true
  def stream_blocks(buffer, doc), do: parse(buffer, doc)

  @impl true
  def heex_prepare(%Document{source: source} = doc) when is_binary(source),
    do: %{doc | source: Markup.Carve.HEEx.Preprocessor.rewrite(source)}

  def heex_prepare(doc), do: doc

  @lint_schema [
    extensions: [type: {:list, :any}, default: [], doc: "As the `:extensions` option."],
    parse: [type: :keyword_list, default: [], doc: "As the `:parse` option."],
    raw_html: [type: :boolean, default: false, doc: "As `render: [raw_html: ...]`."],
    rules: [
      type: {:map, :string, {:in, [:on, :off]}},
      default: %{},
      doc: "Turn catalog rules on or off by id, e.g. `%{\"caption-looking-paragraph\" => :off}`."
    ],
    platforms: [
      type: {:list, {:in, [:github]}},
      default: [],
      doc: "Also check portability to these platforms."
    ],
    upgrade: [
      type: :boolean,
      default: false,
      doc: "Also report the Carve 0.1 migration notices."
    ]
  ]

  @doc """
  Lints Carve source, returning carve-rs's diagnostics in source order.

  Offsets in each `Markup.Carve.LintWarning` are UTF-8 byte offsets into `source`.

      iex> [warning] = Markup.Carve.lint("{#orphan}\\n")
      iex> warning.rule
      "unattached-block-attribute"

  ## Options

  #{NimbleOptions.docs(@lint_schema)}
  """
  @spec lint(String.t(), keyword()) :: [Markup.Carve.LintWarning.t()]
  def lint(source, opts \\ []) when is_binary(source) do
    opts = NimbleOptions.validate!(opts, @lint_schema)

    doc =
      Document.new(__MODULE__,
        extensions: opts[:extensions],
        parse: opts[:parse],
        render: [raw_html: opts[:raw_html]]
      )

    lint = %{
      rules: for({id, setting} <- opts[:rules], do: {id, Atom.to_string(setting)}),
      platforms: Enum.map(opts[:platforms], &Atom.to_string/1),
      upgrade: opts[:upgrade]
    }

    case Native.lint(source, Renderer.native_options(doc), lint) do
      {:ok, warnings} -> warnings
      {:error, reason} -> raise Error.native(reason)
    end
  end

  @doc """
  The carve-rs standard extension names accepted by the `:extensions` option.

      iex> :table_of_contents in Markup.Carve.extensions()
      true
  """
  @spec extensions() :: [atom()]
  def extensions, do: Extensions.names()
end
