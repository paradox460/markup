defmodule Markup.Sigil do
  @moduledoc """
  The `~MU` sigil, evaluated at compile time.

  The modifier is an optional lowercase language id followed by an optional
  uppercase format:

    * `~MU"..."` - a `%Markup.Document{}` with the parsed nodes
    * `~MU"..."HTML` - the rendered HTML string
    * `~MU"..."HEEX` - a `Phoenix.LiveView.Rendered`; requires `assigns` in scope
      and `{:phoenix_live_view, "~> 1.2"}`
    * `~MU"..."XML`, `MD`, `TEXT`, `ANSI`, `CARVE` - `:xml`, `:markdown`,
      `:plain_text`, `:ansi` or `:carve` output, when the language supports it

  Without a language id the language comes from `use Markup, language: id`, then
  the usual resolution (see `Markup.Languages.resolve/2`). Options come from
  `use Markup, opts`.

      ~MU"*a*"djotHTML
      ~MU"# a"markdown
      ~MU"x"HTML   # with `use Markup, language: :carve`
  """

  @formats %{
    "XML" => :xml,
    "MD" => :markdown,
    "TEXT" => :plain_text,
    "ANSI" => :ansi,
    "CARVE" => :carve
  }

  @doc "Markup sigil; see the module docs."
  defmacro sigil_MU({:<<>>, _meta, [source]}, modifiers) when is_binary(source) do
    opts = (__CALLER__.module && Module.get_attribute(__CALLER__.module, :markup_options)) || []
    modifier = List.to_string(modifiers)
    {id, format} = split(modifier)

    opts =
      case id do
        "" -> opts
        id -> Keyword.put(opts, :language, language_id!(id, modifier))
      end

    case format do
      "" ->
        doc = Markup.parse_document!(source, opts)
        Macro.escape(%{Markup.Document.new(doc.language) | nodes: doc.nodes})

      "HTML" ->
        Markup.to_html!(source, opts)

      "HEEX" ->
        html =
          case Markup.HEEx.render_template(source, opts) do
            {:ok, html} -> html
            {:error, exception} -> raise exception
          end

        Markup.HEEx.compile(html, %{__CALLER__ | line: __CALLER__.line + 1})

      format when is_map_key(@formats, format) ->
        Markup.convert!(source, Map.fetch!(@formats, format), opts)

      _ ->
        raise ArgumentError, "unsupported ~MU modifier: #{modifier}"
    end
  end

  defp split(modifier) do
    case Regex.run(~r/\A([a-z]*)(.*)\z/s, modifier, capture: :all_but_first) do
      [id, format] -> {id, format}
    end
  end

  defp language_id!(id, modifier) do
    case Enum.find(Markup.Languages.all(), &(Atom.to_string(&1.id()) == id)) do
      nil -> raise ArgumentError, "unsupported ~MU modifier: #{modifier}"
      language -> language.id()
    end
  end
end
