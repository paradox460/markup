defmodule Markup do
  @moduledoc """
  One API for parsing, editing and rendering markup languages.

  The `markup` package holds the shared machinery: `Markup.Document` (a node
  tree plus a plugin pipeline), Access/Enumerable over nodes, traversal,
  streaming, the `~MU` sigil and HEEx rendering. The languages themselves live
  in separate packages that implement `Markup.Language`:

    * `markup_markdown` - CommonMark/GFM via comrak (`:markdown`)
    * `markup_djot` - [Djot](https://djot.net) via jotdown (`:djot`)
    * `markup_carve` - [Carve](https://markup-carve.github.io/carve/) via carve-rs (`:carve`)

  Add a language package to your deps and it's picked up automatically (see
  `Markup.Languages`). If you only have one language installed, every function
  uses it. If you have several, pass `language: :id` or set a default:

      config :markup, default_language: :markdown

  ## Examples

      Markup.to_html!("Hello *world*", language: :djot)
      #=> "<p>Hello <strong>world</strong></p>\\n"

      {:ok, doc} = Markup.parse_document("# Title", language: :markdown)
      Markup.convert!(doc, :markdown)

  ## `use Markup`

  `use Markup, opts` requires `Markup`, imports `Markup.Sigil` and stores `opts`
  in `@markup_options`, which `~MU` uses at compile time.
  """

  alias Markup.{Document, Languages}

  @typedoc "Source text or a document."
  @type source :: String.t() | Document.t()

  @doc """
  Builds a document. `:source` gets parsed when the pipeline runs, and
  `:language` picks the language (see `Markup.Languages.resolve/2`). Everything
  else goes to `Markup.Document.put_options/2`.
  """
  @spec new(keyword()) :: Document.t()
  def new(opts \\ []) do
    {source, opts} = Keyword.pop(opts, :source)
    language = Languages.resolve(opts, nil)

    language
    |> Document.new(Keyword.delete(opts, :language))
    |> Document.put_source(source)
  end

  @doc "Parses source into a `Markup.Document` and runs the pipeline."
  @spec parse_document(String.t(), keyword()) :: {:ok, Document.t()} | {:error, Exception.t()}
  def parse_document(source, opts \\ []) when is_binary(source) do
    case Document.run(new([source: source] ++ opts)) do
      {_doc, exception} -> {:error, exception}
      doc -> {:ok, doc}
    end
  end

  @doc "Like `parse_document/2` but raises on error."
  @spec parse_document!(String.t(), keyword()) :: Document.t()
  def parse_document!(source, opts \\ []), do: source |> parse_document(opts) |> unwrap!()

  @doc "Renders source or a document to HTML; see `convert/3`."
  @spec to_html(source(), keyword()) :: {:ok, String.t()} | {:error, Exception.t()}
  def to_html(source_or_doc, opts \\ []), do: convert(source_or_doc, :html, opts)

  @doc "Like `to_html/2` but raises on error."
  @spec to_html!(source(), keyword()) :: String.t()
  def to_html!(source_or_doc, opts \\ []), do: source_or_doc |> to_html(opts) |> unwrap!()

  @doc """
  Renders source or a document to `format`, which has to be one of the
  language's `formats/0` (e.g. `:html`, `:xml`, `:markdown`, `:plain_text`).
  `opts` are merged into the document options (see `new/1`).
  """
  @spec convert(source(), atom(), keyword()) :: {:ok, String.t()} | {:error, Exception.t()}
  def convert(source_or_doc, format, opts \\ []) when is_atom(format) do
    doc = document(source_or_doc, opts)
    language = doc.language

    cond do
      format not in language.formats() ->
        {:error,
         %Markup.Error{
           reason: {:unsupported_format, language.id(), format},
           message:
             "#{language.id()} cannot render #{inspect(format)}; formats: #{inspect(language.formats())}"
         }}

      fast_path?(doc) ->
        language.render_source(doc.source, doc, format, %{heex: false})

      true ->
        render(doc, format, %{heex: false})
    end
  end

  @doc "Like `convert/3` but raises on error."
  @spec convert!(source(), atom(), keyword()) :: String.t()
  def convert!(source_or_doc, format, opts \\ []),
    do: source_or_doc |> convert(format, opts) |> unwrap!()

  @doc false
  # Runs the pipeline and renders with the language's tree path.
  def render(%Document{} = doc, format, ctx) do
    case Document.run(Document.put_private(doc, :heex, ctx.heex)) do
      {_doc, exception} -> {:error, exception}
      doc -> doc.language.render(doc, format, ctx)
    end
  end

  defp fast_path?(doc) do
    doc.nodes == [] and is_binary(doc.source) and doc.current_steps == [] and
      Languages.exports?(doc.language, :render_source, 4)
  end

  @doc false
  # Builds a document from source, or merges options into an existing one.
  @spec document(source(), keyword()) :: Document.t()
  def document(source, opts) when is_binary(source), do: new([source: source] ++ opts)

  def document(%Document{} = doc, opts) do
    language = Languages.resolve(opts, doc)

    doc
    |> Document.put_language(language)
    |> Document.put_options(Keyword.delete(opts, :language))
  end

  @doc """
  The output formats of an installed language.

      Markup.formats(:carve)
      #=> [:html, :markdown, :plain_text, :ansi, :carve]
  """
  @spec formats(atom()) :: [atom()]
  def formats(language), do: Languages.fetch!(language).formats()

  @doc "The ids of the installed languages."
  @spec languages() :: [atom()]
  def languages, do: Enum.map(Languages.all(), & &1.id())

  @safe_html_schema [
    sanitize: [type: {:or, [nil, :keyword_list]}, default: []],
    escape: [type: :boolean, default: false],
    heex: [type: :boolean, default: false],
    language: [type: :atom]
  ]

  @doc """
  Sanitizes and/or escapes an HTML string. Plugins use this when they build raw
  HTML nodes that need to be safe.

  ## Options

    * `:sanitize` - options (see `Markup.Sanitize`) merged over the language's
      default sanitize options, or `nil` to skip sanitizing. Defaults to `[]`
      (the language defaults).
    * `:escape` - HTML-escape `& < > " '` after sanitizing. Defaults to `false`.
    * `:heex` - replace `{` and `}` with `&lbrace;` / `&rbrace;` as the last
      step, so `to_heex/2` doesn't read the HTML as HEEx expressions. From a
      step, pass `Markup.Document.get_private(doc, :heex, false)`. Defaults to `false`.
    * `:language` - the language whose sanitizer and defaults to use. Defaults
      to the first installed language.
  """
  @spec safe_html(String.t(), keyword()) :: String.t()
  def safe_html(html, opts \\ []) when is_binary(html) do
    opts = NimbleOptions.validate!(opts, @safe_html_schema)

    language =
      case {opts[:language], Languages.all()} do
        {nil, [language | _]} -> language
        {nil, []} -> raise Languages.no_languages()
        {id, _} -> Languages.fetch!(id)
      end

    sanitize =
      case opts[:sanitize] do
        nil -> nil
        kw -> language |> Markup.Sanitize.merge([], kw) |> Markup.Sanitize.prepare() |> Map.new()
      end

    case language.safe_html(html, sanitize, opts[:escape]) do
      {:ok, html} ->
        if opts[:heex], do: Markup.Sanitize.escape_braces(html), else: html

      {:error, reason} ->
        raise Markup.Error, reason: {:safe_html, reason}, message: "safe_html failed: #{reason}"
    end
  end

  @doc """
  Streams chunks of source and emits `{id, %Markup.Document{}}` for each
  top-level block that's new or has changed. A later emission with the same id
  replaces the earlier one, and an empty document means the block was removed.

  `opts` work as in `new/1` (plugins attach once), except `:source` isn't accepted.
  """
  @spec stream(Enumerable.t(), keyword()) :: Enumerable.t()
  defdelegate stream(enumerable, opts \\ []), to: Markup.Stream

  @doc "Traverses and updates the tree post-order; returning `nil` or `:pop` removes a node."
  defdelegate traverse_and_update(doc, fun), to: Markup.Document.Traversal

  @doc "Like `traverse_and_update/2` with an accumulator; the function returns `{node, acc}`."
  defdelegate traverse_and_update(doc, acc, fun), to: Markup.Document.Traversal

  defp unwrap!({:ok, value}), do: value
  defp unwrap!({:error, exception}), do: raise(exception)

  @doc false
  defmacro __using__(opts) do
    quote do
      require Markup
      import Markup.Sigil
      @markup_options unquote(opts)
    end
  end

  @doc """
  Renders markup with HEEx components and expressions into a
  `Phoenix.LiveView.Rendered`.

  You'll need `{:phoenix_live_view, "~> 1.2"}`. Which HEEx constructs get
  recognized depends on the language. Assigns come from the `:assigns` option.
  The template is compiled at runtime with the caller's environment, so your
  imports (e.g. `Phoenix.Component`) apply. `sanitize:` isn't supported.
  """
  defmacro to_heex(source, opts \\ []) do
    ensure_live_view!()

    quote do
      Markup.HEEx.__to_heex__(unquote(source), unquote(opts), unquote(Macro.escape(__CALLER__)))
    end
  end

  @doc "Like `to_heex/2` but raises on error."
  defmacro to_heex!(source, opts \\ []) do
    ensure_live_view!()

    quote do
      Markup.HEEx.__to_heex__!(unquote(source), unquote(opts), unquote(Macro.escape(__CALLER__)))
    end
  end

  defp ensure_live_view! do
    unless Markup.HEEx.live_view_available?() do
      raise ArgumentError, ~s(Markup.to_heex/2 requires {:phoenix_live_view, "~> 1.2"})
    end
  end
end
