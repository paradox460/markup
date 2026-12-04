# Node structs for the Carve document tree, generated from one table that
# mirrors carve's AST exchange schema (resources/ast-schema.json). The same
# table drives the JSON codec (Markup.Carve.AST), Access, traversal and Enumerable.
#
# Row: {json_type, module, fields, opts}. A field is {field, default} (JSON key
# is the camelized field, kind :scalar), {field, default, kind}, or
# {field, json_key, default, kind}. Every row gets `attrs` and `pos` appended
# unless `opts` sets `attrs: false`. `opts[:kind]` is the node's
# `Markup.Node` kind.
#
# Kinds: :blocks / :inlines (node lists), :block (one required node), :attrs,
# :pos, :pairs (list of Markup.Carve.RubyPair), :json (opaque decoded JSON), :scalar.
#
# Fields shared across languages use the common Elixir names (`literal`, `url`)
# and keep carve's JSON key in the 4-tuple form.

table = [
  {"abbreviation", Markup.Carve.Abbreviation, [abbr: "", expansion: ""], []},
  {"abbreviation_def", Markup.Carve.AbbreviationDef, [abbr: "", expansion: ""], []},
  {"admonition", Markup.Carve.Admonition,
   [{:kind, ""}, {:title, nil, :inlines}, {:label, nil}, {:nodes, "children", [], :blocks}], []},
  {"autolink", Markup.Carve.Autolink, [{:url, "href", "", :scalar}, {:text, nil}], kind: :link},
  {"block_extension", Markup.Carve.BlockExtension,
   [{:name, ""}, {:version, nil}, {:fallback, nil, :block}, {:payload, nil, :json}], []},
  {"block_quote", Markup.Carve.BlockQuote, [{:nodes, "children", [], :blocks}, {:fenced, nil}],
   kind: :block_quote},
  {"caption_number", Markup.Carve.CaptionNumber, [n: nil], []},
  {"cell_wrap", Markup.Carve.CellWrap, [line: 0, row: nil, col: nil], attrs: false},
  {"citation", Markup.Carve.Citation,
   [
     {:key, ""},
     {:prefix, nil, :inlines},
     {:locator, nil, :inlines},
     {:locator_label, nil},
     {:locator_value, nil},
     {:suffix, nil, :inlines},
     {:suppress_author, false},
     {:mode, nil},
     {:number, nil},
     {:use_index, nil}
   ], attrs: false},
  {"citation_definition", Markup.Carve.CitationDefinition,
   [{:key, ""}, {:nodes, "children", [], :inlines}], []},
  {"citation_group", Markup.Carve.CitationGroup,
   [{:nodes, "items", [], :blocks}, {:raw, ""}, {:mode, nil}], []},
  {"code", Markup.Carve.Code, [{:literal, "value", "", :scalar}, {:cell_wraps, nil, :json}],
   kind: :code},
  {"code_block", Markup.Carve.CodeBlock,
   [{:literal, "content", "", :scalar}, {:lang, nil}, {:header, nil}, {:label, nil}],
   kind: :code_block},
  {"comment", Markup.Carve.Comment, [block: false, delimited: nil, form: nil, content: ""], []},
  {"critic_comment", Markup.Carve.CriticComment, [text: ""], []},
  {"definition_description", Markup.Carve.DefinitionDescription,
   [{:nodes, "children", [], :blocks}], []},
  {"definition_list", Markup.Carve.DefinitionList,
   [{:nodes, "items", [], :blocks}, {:loose, nil}], []},
  {"definition_term", Markup.Carve.DefinitionTerm, [{:nodes, "children", [], :inlines}], []},
  {"delete", Markup.Carve.Delete, [{:nodes, "children", [], :inlines}], kind: :strikethrough},
  {"directive", Markup.Carve.Directive,
   [{:kind, ""}, {:title, nil, :inlines}, {:nodes, "children", [], :blocks}, {:label, nil}], []},
  {"div", Markup.Carve.Div, [{:nodes, "children", [], :blocks}, {:label, nil}], []},
  {"emphasis", Markup.Carve.Emphasis, [{:nodes, "children", [], :inlines}], kind: :emphasis},
  {"escaped_text", Markup.Carve.EscapedText, [value: ""], []},
  {"figure", Markup.Carve.Figure,
   [{:target, nil, :block}, {:caption, [], :inlines}, {:short_caption, nil, :inlines}], []},
  {"figure_group", Markup.Carve.FigureGroup,
   [{:nodes, "children", [], :blocks}, {:caption, nil, :inlines}], []},
  {"footnote", Markup.Carve.Footnote, [{:label, ""}, {:nodes, "children", [], :blocks}], []},
  {"footnote_ref", Markup.Carve.FootnoteRef, [label: "", number: nil], []},
  {"frontmatter", Markup.Carve.Frontmatter, [format: "", content: ""], attrs: false},
  {"hard_break", Markup.Carve.HardBreak, [], kind: :hard_break},
  {"heading", Markup.Carve.Heading, [{:level, 1}, {:nodes, "children", [], :inlines}],
   kind: :heading},
  {"heading_ref", Markup.Carve.HeadingRef, [target: "", href: nil], []},
  {"highlight", Markup.Carve.Highlight, [{:nodes, "children", [], :inlines}], []},
  {"image", Markup.Carve.Image,
   [
     {:url, "src", "", :scalar},
     {:alt, ""},
     {:title, nil},
     {:ref, nil},
     {:resolved, nil},
     {:raw_ref, nil}
   ], kind: :image},
  {"inline_extension", Markup.Carve.InlineExtension,
   [{:name, ""}, {:nodes, "content", [], :inlines}], []},
  {"inline_footnote", Markup.Carve.InlineFootnote,
   [{:nodes, "inline", [], :inlines}, {:number, nil}], []},
  {"insert", Markup.Carve.Insert, [{:nodes, "children", [], :inlines}], []},
  {"line_block", Markup.Carve.LineBlock,
   [{:nodes, "children", [], :blocks}, {:lines, nil, :json}], []},
  {"link", Markup.Carve.Link,
   [
     {:url, "href", "", :scalar},
     {:title, nil},
     {:nodes, "children", [], :inlines},
     {:ref, nil},
     {:resolved, nil},
     {:raw_ref, nil}
   ], kind: :link},
  {"link_reference_definition", Markup.Carve.LinkReferenceDefinition,
   [label: "", href: "", title: nil], []},
  {"list", Markup.Carve.List,
   [
     {:ordered, false},
     {:tight, false},
     {:nodes, "items", [], :blocks},
     {:start, nil},
     {:ol_type, nil},
     {:delim, nil},
     {:bare_marker, nil},
     {:bullet_char, nil}
   ], kind: :list},
  {"list_item", Markup.Carve.ListItem,
   [{:nodes, "children", [], :blocks}, {:checked, nil}, {:task_state, nil}], kind: :list_item},
  {"literal_inline", Markup.Carve.LiteralInline, [content: ""], []},
  {"math", Markup.Carve.Math,
   [
     {:display, false},
     {:content, ""},
     {:cell_wraps, nil, :json},
     {:label, nil},
     {:number, nil}
   ], []},
  {"mention", Markup.Carve.Mention, [user: ""], []},
  {"non_breaking_space", Markup.Carve.NonBreakingSpace, [], []},
  {"paragraph", Markup.Carve.Paragraph, [{:nodes, "children", [], :inlines}, {:block_image, nil}],
   kind: :paragraph},
  {"raw_block", Markup.Carve.RawBlock, [{:format, ""}, {:literal, "content", "", :scalar}], []},
  {"raw_inline", Markup.Carve.RawInline,
   [{:format, ""}, {:literal, "content", "", :scalar}, {:cell_wraps, nil, :json}], []},
  {"ruby", Markup.Carve.Ruby, [{:pairs, [], :pairs}], []},
  {"section", Markup.Carve.Section, [{:nodes, "children", [], :blocks}, {:level, nil}], []},
  {"small_caps", Markup.Carve.SmallCaps, [{:nodes, "children", [], :inlines}], []},
  {"smart_punctuation", Markup.Carve.SmartPunctuation, [kind: "", value: "", glyph: nil], []},
  {"soft_break", Markup.Carve.SoftBreak, [], kind: :soft_break},
  {"span", Markup.Carve.Span, [{:nodes, "children", [], :inlines}], []},
  {"strike", Markup.Carve.Strike, [{:nodes, "children", [], :inlines}], kind: :strikethrough},
  {"strong", Markup.Carve.Strong, [{:nodes, "children", [], :inlines}, {:bold_italic, nil}],
   kind: :strong},
  {"subscript", Markup.Carve.Subscript, [{:nodes, "children", [], :inlines}], []},
  {"substitution", Markup.Carve.Substitution, [{:old, [], :inlines}, {:new, [], :inlines}], []},
  {"superscript", Markup.Carve.Superscript, [{:nodes, "children", [], :inlines}], []},
  {"symbol", Markup.Carve.Symbol, [name: ""], []},
  {"table", Markup.Carve.Table,
   [
     {:nodes, "rows", [], :blocks},
     {:separator_widths, nil, :json},
     {:source_format, nil},
     {:caption, nil, :inlines},
     {:short_caption, nil, :inlines},
     {:columns, nil, :json},
     {:row_groups, nil, :json}
   ], kind: :table},
  {"table_cell", Markup.Carve.TableCell,
   [
     {:header, false},
     {:nodes, "children", nil, :inlines},
     {:blocks, nil, :blocks},
     {:span, nil},
     {:colspan, nil},
     {:rowspan, nil},
     {:align, nil},
     {:valign, nil}
   ], kind: :table_cell},
  {"table_row", Markup.Carve.TableRow,
   [{:nodes, "cells", [], :blocks}, {:continuation_lines, nil}], kind: :table_row},
  {"tag", Markup.Carve.Tag, [name: ""], []},
  {"text", Markup.Carve.Text, [{:literal, "value", "", :scalar}], kind: :text},
  {"thematic_break", Markup.Carve.ThematicBreak, [marker: nil], kind: :thematic_break},
  {"underline", Markup.Carve.Underline, [{:nodes, "children", [], :inlines}], []}
]

camel = fn field ->
  [first | rest] = field |> Atom.to_string() |> String.split("_")
  Enum.join([first | Enum.map(rest, &String.capitalize/1)])
end

normalize = fn
  {field, default} -> {field, camel.(field), default, :scalar}
  {field, default, kind} -> {field, camel.(field), default, kind}
  {_, _, _, _} = full -> full
end

table =
  for {type, module, fields, opts} <- table do
    fields = Enum.map(fields, normalize)

    extra =
      if Keyword.get(opts, :attrs, true),
        do: [{:attrs, "attrs", nil, :attrs}, {:pos, "pos", nil, :pos}],
        else: [{:pos, "pos", nil, :pos}]

    {type, module, fields ++ extra, opts[:kind]}
  end

defmodule Markup.Carve.Pos do
  @moduledoc """
  A node's source span, present when parsed with `parse: [positions: true]`.

  Lines are 1-based. Columns and offsets count Unicode codepoints (not bytes);
  `end_column` and `end_offset` are exclusive.
  """
  defstruct start_line: nil,
            end_line: nil,
            start_column: nil,
            end_column: nil,
            start_offset: nil,
            end_offset: nil,
            file: nil

  @type t :: %__MODULE__{}
end

defmodule Markup.Carve.RubyPair do
  @moduledoc "One base/annotation pair of a `Markup.Carve.Ruby` node."
  use Markup.Node, children: [:base, :annotation]
  defstruct base: [], annotation: []
  @type t :: %__MODULE__{base: [struct()], annotation: [struct()]}
end

defmodule Markup.Carve.Raw do
  @moduledoc """
  Raw HTML emitted verbatim in HTML output. It bypasses `safe:` and profiles, so
  with either set, rendering fails with reason `:raw_not_allowed` unless
  `render: [allow_raw: true]`.

  The parser never produces it; it's for plugins (build the content with
  `Markup.safe_html/2`). Non-HTML outputs write it as a raw `html` node.
  """
  use Markup.Node, children: [], kind: :raw
  defstruct literal: ""
  @type t :: %__MODULE__{literal: String.t()}
end

child_kinds = [:blocks, :inlines, :block, :pairs]

for {type, module, fields, kind} <- table do
  children = for {f, _, _, kind} <- fields, kind in child_kinds, do: f

  defmodule module do
    @moduledoc "The Carve `#{type}` node.\n\nFields: " <>
                 Enum.map_join(fields, ", ", fn {f, _, _, _} -> "`#{inspect(f)}`" end) <> "."
    @markup_children children
    use Markup.Node, children: @markup_children, kind: kind
    defstruct Enum.map(fields, fn {field, _, default, _} -> {field, default} end)
    @type t :: %__MODULE__{}
  end
end

defmodule Markup.Carve.Nodes do
  @moduledoc false

  @modules Enum.map(table, &elem(&1, 1)) ++ [Markup.Carve.Raw, Markup.Carve.RubyPair]

  @doc "Every node module, plus `Markup.Carve.Raw` and `Markup.Carve.RubyPair`."
  def modules, do: @modules

  for {type, module, fields, _kind} <- table do
    spec = %{type: type, fields: Enum.map(fields, fn {f, k, _, kind} -> {f, k, kind} end)}

    def spec(unquote(module)), do: unquote(Macro.escape(spec))
    def module_for(unquote(type)), do: unquote(module)
  end

  def spec(_), do: nil
  def module_for(_), do: nil
end
