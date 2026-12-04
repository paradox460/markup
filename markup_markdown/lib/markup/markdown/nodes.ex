# Node structs for the Markdown document tree, generated from the
# `MDExNative.Comrak.*` structs of the installed mdex_native so their fields
# always match the NIF. Node list from MDEx.ComrakConverter (MIT, Leandro
# Pereira, https://github.com/leandrocp/mdex).

for name <- [:Sourcepos, :Attributes] do
  source = Module.concat(MDExNative.Comrak, name)

  defmodule Module.concat(Markup.Markdown, name) do
    @moduledoc "Mirrors `#{inspect(source)}`."
    defstruct source |> struct() |> Map.from_struct() |> Map.to_list()
    @type t :: %__MODULE__{}
  end
end

defmodule Markup.Markdown.Nodes do
  @moduledoc false

  @names ~w(
    Alert BlockDirective BlockId BlockQuote Callout CalloutTitle Code CodeBlock CommentInline DescriptionDetails
    DescriptionItem DescriptionList DescriptionTerm Emph Escaped EscapedTag
    FootnoteDefinition FootnoteReference FrontMatter GridTable GridTableCell GridTableColumn GridTableRow Heading HeexBlock HeexInline
    Highlight HtmlBlock HtmlInline Image Insert LineBreak Link List ListItem Math MathBlock
    MultilineBlockQuote MultilineComment Paragraph Raw ShortCode SoftBreak SpoileredText
    Strikethrough Strong Subscript Subtext Superscript Table TableCell TableRow
    TaskItem Text ThematicBreak Underline WikiLink
  )a

  # Names whose struct exists in the installed mdex_native.
  @doc false
  def names, do: Enum.filter(@names, &Code.ensure_loaded?(Module.concat(MDExNative.Comrak, &1)))

  @doc false
  # A default field value with comrak structs swapped for their Markup.Markdown
  # counterparts (only `%MDExNative.Comrak.Sourcepos{}` occurs today).
  def default(%MDExNative.Comrak.Sourcepos{} = pos),
    do: struct(Markup.Markdown.Sourcepos, Map.from_struct(pos))

  def default(%MDExNative.Comrak.Attributes{} = attrs),
    do: struct(Markup.Markdown.Attributes, Map.from_struct(attrs))

  def default(value), do: value
end

kinds = %{
  Text: :text,
  Strong: :strong,
  Emph: :emphasis,
  Strikethrough: :strikethrough,
  Code: :code,
  CodeBlock: :code_block,
  Link: :link,
  Image: :image,
  Heading: :heading,
  Paragraph: :paragraph,
  List: :list,
  ListItem: :list_item,
  TaskItem: :list_item,
  BlockQuote: :block_quote,
  MultilineBlockQuote: :block_quote,
  Table: :table,
  TableRow: :table_row,
  TableCell: :table_cell,
  ThematicBreak: :thematic_break,
  SoftBreak: :soft_break,
  LineBreak: :hard_break,
  Raw: :raw
}

for name <- Markup.Markdown.Nodes.names() do
  source = Module.concat(MDExNative.Comrak, name)

  fields =
    source
    |> struct()
    |> Map.from_struct()
    |> Enum.sort()
    |> Enum.map(fn {key, value} -> {key, Markup.Markdown.Nodes.default(value)} end)

  defmodule Module.concat(Markup.Markdown, name) do
    @moduledoc """
    A Markdown node that mirrors `#{inspect(source)}`.

    Fields: `#{inspect(Keyword.keys(fields))}`.
    """
    use Markup.Node,
      children: if(Keyword.has_key?(fields, :nodes), do: [:nodes], else: []),
      kind: kinds[name]

    defstruct fields
    @type t :: %__MODULE__{}
  end
end
