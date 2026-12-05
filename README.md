# Markup

<div align=center>

[![Hex.pm](https://img.shields.io/hexpm/v/markup?style=for-the-badge&color=%23714a94)](https://hex.pm/packages/markup)
[![Hexdocs](https://img.shields.io/badge/hex-docs-714a94?style=for-the-badge&logo=elixir)](https://hexdocs.pm/markup)

</div>

All your markup parsing needs in a single clean API.

| Package | Language | Engine | Output Formats |
| --- | --- | --- | --- |
| `markup_markdown` | CommonMark / GFM (`:markdown`) | [comrak](https://github.com/kivikakk/comrak) via `mdex_native` | `:html`, `:xml`, `:markdown` |
| `markup_djot` | [Djot](https://djot.net) (`:djot`) | [jotdown](https://crates.io/crates/jotdown) | `:html` |
| `markup_carve` | [Carve](https://markup-carve.github.io/carve/) 0.2 (`:carve`) | [carve-rs](https://github.com/markup-carve/carve-rs) | `:html`, `:markdown`, `:plain_text`, `:ansi`, `:carve` |

The design is heavily inspired by [MDEx](https://hex.pm/packages/mdex): a document AST with `Access` and `Enumerable`, a plugin pipeline, sanitization, HEEx and streaming.

## Features

- One API for Markdown, [Djot](https://djot.net) and [Carve](https://markup-carve.github.io/carve/); install only the languages you need
- CommonMark and [GitHub Flavored Markdown](https://github.github.com/gfm), with comrak's extensions
- Formats:
  - HTML
  - [Phoenix HEEx](https://hexdocs.pm/phoenix_live_view/Phoenix.LiveView.Rendered.html)
  - Markdown (from Markdown and Carve)
  - XML (CommonMark XML, from Markdown)
  - Plain text, ANSI and canonical Carve (from Carve)
- Floki-like [Document AST](https://hexdocs.pm/markup/Markup.Document.html), shared by every language
- Language-neutral node kinds, so a selector like `:emphasis` works on any document
- Req-like [Document pipeline API](https://hexdocs.pm/markup/Markup.Document.html) for plugins
- Phoenix HEEx components and expressions
- Native Elixir [Stream](https://hexdocs.pm/markup/Markup.html#stream/2) for markup chunks
- Syntax highlighting with [Lumis](https://hex.pm/packages/lumis) or [syntect](https://github.com/syntect/syntect)
- Code block decorators (Djot and Carve)
- HTML sanitization with [ammonia](https://crates.io/crates/ammonia)
- [~MU sigil](https://hexdocs.pm/markup/Markup.Sigil.html) for documents, HTML, HEEx and every other format
- Carve's restriction profiles, raw HTML control, standard extensions and linter

## Installation

Install `markup` plus the languages you need:

```elixir
def deps do
  [
    {:markup, "~> 0.1"},
    {:markup_djot, "~> 0.1"}
  ]
end
```

Languages register themselves, so nominally you don't need any config. If you only have one language installed, no configuration is needed. With several, pass `language:` at each invocation, or set a default:

```elixir
config :markup, default_language: :markdown
```

## Usage

```elixir

# Simple!
Markup.to_html!("hello *world*", language: :djot)
# => "<p>hello <strong>world</strong></p>\n"

# Move through the AST!
{:ok, doc} = Markup.parse_document("# Title\n\nSome **bold**", language: :markdown)
doc[:strong]
# => [%Markup.Markdown.Strong{...}]

# Pipelines!
doc
|> Markup.Document.update_nodes(:text, &%{&1 | literal: String.upcase(&1.literal)})
|> Markup.convert!(:markdown)

Markup.convert!("/hi/", :plain_text, language: :carve)
Markup.formats(:carve)
# => [:html, :markdown, :plain_text, :ansi, :carve]
```

### Documents and plugins

All languages share `Markup.Document`. Nodes are language specific, but are derived from a common counterpart that declares a kind (`Markup.Node.kinds/0`). Bare atom selectors indicate the general "kind" of a node, like `:emphasis` or `:strikethrough`, and match that kind in any language. Language specific things, like Carve and Djot's custom spans, are handled only through the specific language nodes. Nodes generally use the same field names, so plugin development can be generally language agnostic.

A plugin is a module with `attach/2`:

```elixir
defmodule ShoutPlugin do
  alias Markup.Document

  def attach(doc, opts) do
    doc
    |> Document.register_options([:shout])
    |> Document.put_options(opts)
    |> Document.append_steps(shout: &shout/1)
  end

  defp shout(doc) do
    if Document.get_option(doc, :shout),
      do: Document.update_nodes(doc, :text, &%{&1 | literal: String.upcase(&1.literal)}),
      else: doc
  end
end

Markup.to_html!("hi", language: :djot, plugins: [{ShoutPlugin, shout: true}])
# => "<p>HI</p>\n"
```

Steps can read private keys with `Markup.Document.get_private/3`: `:heex` (`true`
while rendering HEEx) and `:stream` (`%{id: id}` on documents from `Markup.stream/2`).

### Options

Every language accepts `:plugins`, `:assigns`, and `:sanitize`. `sanitize: []` turns on
ammonia with the language's defaults, and any keys you pass merge over them (see
`Markup.Sanitize`). Each language also has its own keys, such as `render:`, `parse:` or
`syntax_highlight:`; check its package docs.

### Sigil

`use Markup` imports `~MU`, which is evaluated at compile time. The modifier is an optional
lowercase language id followed by an optional uppercase format:

```elixir
use Markup

~MU"*a*"djotHTML      # HTML string
~MU"# a"markdown      # %Markup.Document{}
~MU"/a/"carveMD       # Markdown output
```

The other formats are `HEEX`, `XML`, `TEXT`, `ANSI` and `CARVE`. `use Markup,
language: :carve` lets you omit the id.

### HEEx

With `{:phoenix_live_view, "~> 1.2"}`, the `Markup.to_heex/2` macros and `~MU"..."HEEX`
render components and `{@expr}` expressions:

```elixir
use Markup, language: :djot
import Phoenix.Component

def render(assigns) do
  ~MU"""
  Hello {@name}

  <.link href="/x">go</.link>
  """HEEX
end
```

### Streaming

```elixir
chunks
|> Markup.stream(language: :djot)
|> Enum.each(fn {id, doc} -> send(self(), {:block, id, Markup.to_html!(doc)}) end)
```

Each emission replaces the block with the same `id`.

### Syntax Highlighting

You can highlight fenced code blocks with [syntect](https://github.com/syntect/syntect) or [Lumis](https://hex.pm/packages/lumis).
Configure with `syntax_highlight:`, and `nil` (the default) leaves code alone (useful for client-side highlighting):

```elixir
Markup.to_html!(source, language: :djot, syntax_highlight: [engine: :syntect, opts: [theme: "Dracula"]])

Markup.to_html!(source,
  language: :carve,
  syntax_highlight: [engine: :lumis, opts: [formatter: {:html_inline, theme: "onedark"}]]
)
```

How you get each engine depends on the language:

| Language | syntect | Lumis |
| --- | --- | --- |
| Djot, Carve | Built in | Add `{:lumis, "~> 0.10"}` and a parser package such as `{:lumis_wasm_elixir, "~> 0.26"}` |
| Markdown | `config :mdex_native, syntax_highlighter: :syntect` | `config :mdex_native, syntax_highlighter: :lumis`, plus a `lumis_wasm_*` parser package |

Markdown's highlighter is compiled into `mdex_native`, the same way MDEx does it, so
without that config a highlighted render returns `{:error, %MDExNative.SyntaxHighlightError{}}`.

Djot and Carve also read decorators from a code block's attributes, like `theme`,
`pre_class` and `highlight_lines`. See each package's docs for the full list and the
syntax.

## Foundation

Markup is built on top of:

- [comrak](https://crates.io/crates/comrak), through [mdex_native](https://hex.pm/packages/mdex_native), for Markdown
- [jotdown](https://crates.io/crates/jotdown) for Djot
- [carve-rs](https://github.com/markup-carve/carve-rs) for Carve
- [ammonia](https://crates.io/crates/ammonia) for HTML sanitization
- [Lumis](https://hex.pm/packages/lumis) and [syntect](https://crates.io/crates/syntect) for syntax highlighting

None of this would be possible without the trailblazing work of [MDEx](https://github.com/leandrocp/mdex), which defined the overall API design that I borrowed from, as well as the excellent syntax highlighting, sanitization, and parsing approaches.

## Writing a language

Implement `Markup.Language`, define node structs with `use Markup.Node` (passing
`kind:` for nodes that have a common counterpart), and register the module in your
package's `mix.exs`:

```elixir
def application, do: [env: [markup_languages: [MyLang]]]
```

## Repository layout

| Directory | Package |
| --- | --- |
| `core/` | `markup` |
| `markup_markdown/` | `markup_markdown` |
| `markup_djot/` | `markup_djot` |
| `markup_carve/` | `markup_carve` |

Add-on packages depend on `../core` by path. When they're published, `MARKUP_HEX=1` swaps
that for the `{:markup, "~> ..."}` requirement in their `mix.exs`.

## Releasing

Each package is tagged `<package>-v<version>` and released from a pushed commit,
`main@origin` by default. To cut one, bump the version, push it to `main`, wait for CI,
then release:

```sh
mise run release:bump markup_djot 0.2.0
# commit and push to main
mise run release markup_djot
```

`--rev` releases from another pushed revision instead: a jj change id, commit id or
bookmark.

```sh
mise run release:all --rev vptmyryz
```

`release` checks that the revision is on origin, that the package's CI job passed, that
its `CHANGELOG.md` has a section for the version, that you're logged in to Hex, and that
the version is new. CI only runs the jobs of packages a change affects
(`.github/scripts/affected`; a `core/` change runs them all), so the job that counts may
be on an earlier commit, as long as nothing since then affects the package. Then it tags
that commit, pushes the tag, creates its GitHub release with the changelog section as
notes, and publishes the package and its docs to Hex. It builds from an export of the
commit, not your working copy, so local changes don't ship. For `markup_djot` and
`markup_carve`, the tag starts the workflow that builds the precompiled NIFs; `release`
waits for it, then downloads the checksums the Hex package needs. If a release stops
after tagging, running it again on the same revision picks up where it left off.
`--dry-run` runs the checks and builds the package without tagging or publishing.

Bumping `markup` past the add-ons' `markup` requirement widens it for you, so release
`markup` first. `mise run release:all` releases every package whose version isn't on Hex
yet, all from the same revision: `markup` first, then the add-ons in parallel, each
release's output printed whole when it finishes. Parallel releases can't answer Hex's
confirmation prompts, so pass `--yes`, or `--serial` to release one at a time.
