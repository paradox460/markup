# Node structs for the Carve document tree, generated from one table that
# mirrors carve's 2.0 tree schema (spec-data/ast-schema.json in carve-rs 0.2.0).
# The same table drives the JSON codec (Markup.Carve.AST), Access, traversal and
# Enumerable.
#
# Row: {json_type, module, fields, opts}. A field is {field, default} (JSON key
# is the camelized field, kind :scalar), {field, default, kind}, or
# {field, json_key, default, kind}. Every row also gets the common fields
# `attrs`, `pos`, `segments`, `data`, `metadata`, `dir` and `lang`, or the
# subset in `opts[:common]`. `opts[:kind]` is the node's `Markup.Node` kind.
#
# Kinds: :blocks / :inlines (node lists), :block (one node), :attrs, :pos,
# :json (opaque decoded JSON), :scalar.
#
# Fields shared across languages use the common Elixir names (`nodes`,
# `literal`, `url`) and keep carve's JSON key in the 4-tuple form.

table = [
  {"abbreviation", Markup.Carve.Abbreviation,
   [{:key, ""}, {:namespace, "abbr"}, {:expansion, nil}], []},
  {"abbreviation_def", Markup.Carve.AbbreviationDef,
   [{:expansion, ""}, {:key, ""}, {:namespace, "abbr"}], []},
  {"admonition", Markup.Carve.Admonition,
   [
     {:nodes, "children", [], :blocks},
     {:kind, nil},
     {:title, nil, :inlines},
     {:group_label, nil}
   ], []},
  {"autolink", Markup.Carve.Autolink, [{:url, "href", "", :scalar}, {:text, nil}], [kind: :link]},
  {"block_extension", Markup.Carve.BlockExtension,
   [
     {:nodes, "children", [], :blocks},
     {:name, ""},
     {:version, ""},
     {:props, nil, :json},
     {:slots, nil, :slots},
     {:fallback, [], :blocks},
     {:payload, nil, :json},
     {:resource_ids, nil, :json},
     {:source, nil, :json}
   ], []},
  {"block_quote", Markup.Carve.BlockQuote,
   [{:nodes, "children", [], :blocks}, {:caption, nil, :block}], [kind: :block_quote]},
  {"caption", Markup.Carve.Caption, [{:nodes, "children", [], :blocks}, {:short, nil, :inlines}],
   []},
  {"caption_number", Markup.Carve.CaptionNumber, [{:n, nil}], []},
  {"cell_paragraph", Markup.Carve.CellParagraph, [{:nodes, "children", [], :inlines}], []},
  {"citation", Markup.Carve.Citation,
   [
     {:key, ""},
     {:prefix, nil, :inlines},
     {:locator, nil, :json},
     {:suffix, nil, :inlines},
     {:mode, nil},
     {:number, nil},
     {:use_index, nil},
     {:namespace, "citation"}
   ], []},
  {"citation_definition", Markup.Carve.CitationDefinition,
   [{:nodes, "children", [], :inlines}, {:key, ""}, {:namespace, "citation"}], []},
  {"citation_group", Markup.Carve.CitationGroup, [{:nodes, "children", [], :blocks}, {:raw, ""}],
   []},
  {"code", Markup.Carve.Code, [{:literal, "value", "", :scalar}], [kind: :code]},
  {"code_block", Markup.Carve.CodeBlock,
   [
     {:literal, "value", "", :scalar},
     {:caption, nil, :block},
     {:syntax, nil},
     {:title, nil, :inlines},
     {:group_label, nil}
   ], [kind: :code_block]},
  {"comment", Markup.Carve.Comment, [{:form, nil}, {:value, ""}], []},
  {"critic_comment", Markup.Carve.CriticComment, [{:value, ""}], []},
  {"definition_description", Markup.Carve.DefinitionDescription,
   [{:nodes, "children", [], :blocks}], []},
  {"definition_list", Markup.Carve.DefinitionList, [{:nodes, "children", [], :blocks}], []},
  {"definition_term", Markup.Carve.DefinitionTerm, [{:nodes, "children", [], :inlines}], []},
  {"delete", Markup.Carve.Delete, [{:nodes, "children", [], :inlines}], [kind: :strikethrough]},
  {"directive", Markup.Carve.Directive,
   [
     {:nodes, "children", [], :blocks},
     {:kind, nil},
     {:title, nil, :inlines},
     {:group_label, nil},
     {:toc_target, nil}
   ], []},
  {"div", Markup.Carve.Div,
   [{:nodes, "children", [], :blocks}, {:title, nil, :inlines}, {:group_label, nil}], []},
  {"emphasis", Markup.Carve.Emphasis, [{:nodes, "children", [], :inlines}], [kind: :emphasis]},
  {"figure_group", Markup.Carve.FigureGroup,
   [{:nodes, "children", [], :blocks}, {:caption, nil, :block}], []},
  {"footnote", Markup.Carve.Footnote,
   [{:nodes, "children", [], :blocks}, {:key, ""}, {:namespace, "footnote"}], []},
  {"footnote_ref", Markup.Carve.FootnoteRef,
   [{:number, nil}, {:key, ""}, {:namespace, "footnote"}], []},
  {"frontmatter", Markup.Carve.Frontmatter, [{:format, ""}, {:value, ""}], []},
  {"hard_break", Markup.Carve.HardBreak, [], [kind: :hard_break]},
  {"heading", Markup.Carve.Heading,
   [{:nodes, "children", [], :inlines}, {:level, 1}, {:generated_id, nil}], [kind: :heading]},
  {"highlight", Markup.Carve.Highlight, [{:nodes, "children", [], :inlines}], []},
  {"image", Markup.Carve.Image,
   [
     {:url, "src", nil, :scalar},
     {:alt, nil},
     {:decorative, nil},
     {:tooltip, nil},
     {:target_kind, nil},
     {:key, nil},
     {:namespace, nil},
     {:resource_id, nil},
     {:ref_form, nil},
     {:long_description, nil, :blocks}
   ], [kind: :image]},
  {"include", Markup.Carve.Include,
   [
     {:path, ""},
     {:section, nil},
     {:options, nil, :json},
     {:invalid, nil, :json},
     {:file, nil},
     {:nodes, "children", nil, :blocks},
     {:caption, nil, :block}
   ], []},
  {"inline_extension", Markup.Carve.InlineExtension,
   [
     {:nodes, "children", [], :inlines},
     {:name, ""},
     {:version, nil},
     {:props, nil, :json},
     {:slots, nil, :slots},
     {:fallback, nil, :inlines},
     {:payload, nil, :json},
     {:resource_ids, nil, :json},
     {:source, nil, :json}
   ], []},
  {"inline_footnote", Markup.Carve.InlineFootnote,
   [{:nodes, "children", [], :inlines}, {:number, nil}], []},
  {"insert", Markup.Carve.Insert, [{:nodes, "children", [], :inlines}], []},
  {"leaf_extension", Markup.Carve.LeafExtension,
   [{:nodes, "children", [], :inlines}, {:name, ""}], []},
  {"line", Markup.Carve.Line, [{:nodes, "children", [], :inlines}], []},
  {"line_block", Markup.Carve.LineBlock, [{:nodes, "children", [], :blocks}], []},
  {"link", Markup.Carve.Link,
   [
     {:nodes, "children", [], :inlines},
     {:url, "href", nil, :scalar},
     {:tooltip, nil},
     {:target_kind, nil},
     {:key, nil},
     {:namespace, nil},
     {:ref_form, nil}
   ], [kind: :link]},
  {"link_reference_definition", Markup.Carve.LinkReferenceDefinition,
   [{:href, ""}, {:key, ""}, {:namespace, "link"}, {:tooltip, nil}], []},
  {"list", Markup.Carve.List,
   [{:nodes, "children", [], :blocks}, {:marker, nil, :json}, {:spacing, nil}], [kind: :list]},
  {"list_item", Markup.Carve.ListItem, [{:nodes, "children", [], :blocks}, {:task, nil, :json}],
   [kind: :list_item]},
  {"literal_inline", Markup.Carve.LiteralInline, [{:literal, "value", "", :scalar}], []},
  {"math", Markup.Carve.Math,
   [{:display, false}, {:number, nil}, {:value, ""}, {:number_prefix, nil}], []},
  {"mention", Markup.Carve.Mention, [{:target, ""}, {:kind, ""}, {:label, nil}], []},
  {"non_breaking_space", Markup.Carve.NonBreakingSpace, [], []},
  {"paragraph", Markup.Carve.Paragraph,
   [{:nodes, "children", [], :inlines}, {:caption, nil, :block}, {:role, nil}],
   [kind: :paragraph]},
  {"raw_block", Markup.Carve.RawBlock, [{:format, ""}, {:literal, "value", "", :scalar}], []},
  {"raw_inline", Markup.Carve.RawInline, [{:format, ""}, {:literal, "value", "", :scalar}], []},
  {"ruby", Markup.Carve.Ruby, [{:pairs, [], :blocks}], []},
  {"ruby_pair", Markup.Carve.RubyPair, [{:base, [], :inlines}, {:annotation, [], :inlines}], []},
  {"section", Markup.Carve.Section, [{:nodes, "children", [], :blocks}, {:level, nil}], []},
  {"small_caps", Markup.Carve.SmallCaps, [{:nodes, "children", [], :inlines}], []},
  {"smart_punctuation", Markup.Carve.SmartPunctuation,
   [{:kind, nil}, {:glyph, ""}, {:source, ""}], []},
  {"snippet_definition", Markup.Carve.SnippetDefinition,
   [{:name, ""}, {:nodes, "children", [], :inlines}], []},
  {"snippet_use", Markup.Carve.SnippetUse, [{:name, ""}, {:mode, nil}],
   [common: ~w(pos segments data)]},
  {"soft_break", Markup.Carve.SoftBreak, [], [kind: :soft_break]},
  {"span", Markup.Carve.Span, [{:nodes, "children", [], :inlines}], []},
  {"strike", Markup.Carve.Strike, [{:nodes, "children", [], :inlines}], [kind: :strikethrough]},
  {"strong", Markup.Carve.Strong, [{:nodes, "children", [], :inlines}], [kind: :strong]},
  {"subscript", Markup.Carve.Subscript, [{:nodes, "children", [], :inlines}], []},
  {"superscript", Markup.Carve.Superscript, [{:nodes, "children", [], :inlines}], []},
  {"symbol", Markup.Carve.Symbol, [{:name, ""}], []},
  {"table", Markup.Carve.Table,
   [{:nodes, "children", [], :blocks}, {:columns, [], :blocks}, {:caption, nil, :block}],
   [kind: :table]},
  {"table_body", Markup.Carve.TableBody,
   [{:nodes, "children", [], :blocks}, {:row_head_columns, nil}], []},
  {"table_cell", Markup.Carve.TableCell,
   [
     {:nodes, "children", [], :blocks},
     {:header, false},
     {:span, nil},
     {:colspan, nil},
     {:rowspan, nil},
     {:align, nil},
     {:valign, nil},
     {:scope, nil},
     {:header_ids, nil, :json}
   ], [kind: :table_cell]},
  {"table_column", Markup.Carve.TableColumn,
   [
     {:align, nil},
     {:valign, nil},
     {:width, nil},
     {:resolved_align, nil},
     {:resolved_valign, nil}
   ], []},
  {"table_foot", Markup.Carve.TableFoot, [{:nodes, "children", [], :blocks}], []},
  {"table_head", Markup.Carve.TableHead, [{:nodes, "children", [], :blocks}], []},
  {"table_row", Markup.Carve.TableRow, [{:nodes, "children", [], :blocks}], [kind: :table_row]},
  {"tag", Markup.Carve.Tag, [{:name, ""}], []},
  {"text", Markup.Carve.Text, [{:literal, "value", "", :scalar}], [kind: :text]},
  {"thematic_break", Markup.Carve.ThematicBreak, [], [kind: :thematic_break]},
  {"underline", Markup.Carve.Underline, [{:nodes, "children", [], :inlines}], []},
  {"xref", Markup.Carve.Xref, [{:href, nil}, {:key, ""}, {:namespace, nil}, {:display, nil}], []}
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

common = [
  {"attrs", {:attrs, "attrs", nil, :attrs}},
  {"pos", {:pos, "pos", nil, :pos}},
  {"segments", {:segments, "segments", nil, :json}},
  {"data", {:data, "data", nil, :json}},
  {"metadata", {:metadata, "metadata", nil, :json}},
  {"dir", {:dir, "dir", nil, :scalar}},
  {"lang", {:lang, "lang", nil, :scalar}}
]

all_common = Enum.map(common, &elem(&1, 0))

table =
  for {type, module, fields, opts} <- table do
    keep = Keyword.get(opts, :common, all_common)
    extra = for {key, field} <- common, key in keep, do: field
    {type, module, Enum.map(fields, normalize) ++ extra, opts[:kind]}
  end

defmodule Markup.Carve.Pos do
  @moduledoc """
  A node's source span, present when parsed with `parse: [positions: true]`.

  Lines and columns are 1-based. Offsets are UTF-8 byte offsets into the source;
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

defmodule Markup.Carve.Raw do
  @moduledoc """
  Raw HTML emitted verbatim in HTML output. It bypasses profiles, so with
  `profile:` set to anything but `:full`, rendering fails with reason
  `:raw_not_allowed` unless `render: [allow_raw: true]`.

  The parser never produces it; it's for plugins (build the content with
  `Markup.safe_html/2`). Non-HTML outputs write it as a raw `html` node.
  """
  use Markup.Node, children: [], kind: :raw

  defstruct literal: ""
  @type t :: %__MODULE__{literal: String.t()}
end

defmodule Markup.Carve.Slot do
  @moduledoc """
  One named slot of an extension node (`Markup.Carve.BlockExtension` or
  `Markup.Carve.InlineExtension`), holding its content nodes. An extension's
  `slots` field is a list of these, in the tree's key order.

  Extensions render from their slots, so edit slot content to change what a
  claimed extension renders; `fallback` only renders when nothing claims it.
  """
  use Markup.Node, children: [:nodes]

  defstruct name: "", nodes: []
  @type t :: %__MODULE__{name: String.t(), nodes: [struct()]}
end

child_kinds = [:blocks, :inlines, :block, :slots]

for {type, module, fields, kind} <- table do
  children = for {f, _, _, kind} <- fields, kind in child_kinds, do: f

  defmodule module do
    @moduledoc "The Carve `#{type}` node.\n\nFields: " <>
                 Enum.map_join(fields, ", ", fn {f, _, _, _} -> "`#{inspect(f)}`" end) <> "."
    use Markup.Node, children: children, kind: kind

    defstruct Enum.map(fields, fn {field, _, default, _} -> {field, default} end)
    @type t :: %__MODULE__{}
  end
end

defmodule Markup.Carve.Nodes do
  @moduledoc false

  @modules Enum.map(table, &elem(&1, 1)) ++ [Markup.Carve.Raw, Markup.Carve.Slot]

  @doc "Every node module, plus `Markup.Carve.Raw`."
  def modules, do: @modules

  for {type, module, fields, _kind} <- table do
    spec = %{type: type, fields: Enum.map(fields, fn {f, k, _, kind} -> {f, k, kind} end)}

    def spec(unquote(module)), do: unquote(Macro.escape(spec))
    def module_for(unquote(type)), do: unquote(module)
  end

  def spec(_), do: nil
  def module_for(_), do: nil
end
