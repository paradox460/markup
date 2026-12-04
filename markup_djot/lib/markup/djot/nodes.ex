# Node structs for the Djot document tree. Field names mirror
# native/markup_djot_nif/src/ast.rs exactly; change both together.

block = [
  {Markup.Djot.Section, "A section wrapping a heading and the blocks under it.",
   [id: "", nodes: [], attributes: []]},
  {Markup.Djot.Heading,
   "A heading. `has_section` is true when wrapped by a `Markup.Djot.Section` that owns the id.",
   [level: 1, id: "", has_section: false, nodes: [], attributes: []]},
  {Markup.Djot.Paragraph, "A paragraph.", [nodes: [], attributes: []]},
  {Markup.Djot.Blockquote, "A block quote.", [nodes: [], attributes: []]},
  {Markup.Djot.Div, "A `:::` div. `class` is the class given after the fence.",
   [class: "", nodes: [], attributes: []]},
  {Markup.Djot.List,
   """
   A list.

   * `kind` - `:bullet`, `:ordered`, or `:task`
   * `bullet` - `:dash`, `:star`, `:plus` (bullet and task lists), otherwise `nil`
   * `numbering` - `:decimal`, `:alpha_lower`, `:alpha_upper`, `:roman_lower`, `:roman_upper` (ordered only)
   * `style` - `:period`, `:paren`, `:paren_paren` (ordered only)
   * `start` - first number (ordered only)
   """,
   [
     kind: :bullet,
     bullet: :dash,
     numbering: nil,
     style: nil,
     start: nil,
     tight: true,
     nodes: [],
     attributes: []
   ]},
  {Markup.Djot.ListItem, "An item of a bullet or ordered list.", [nodes: [], attributes: []]},
  {Markup.Djot.TaskListItem, "An item of a task list.",
   [checked: false, nodes: [], attributes: []]},
  {Markup.Djot.DescriptionList, "A definition list.", [nodes: [], attributes: []]},
  {Markup.Djot.DescriptionTerm, "A term in a definition list.", [nodes: [], attributes: []]},
  {Markup.Djot.DescriptionDetails, "The details of a definition list term.",
   [nodes: [], attributes: []]},
  {Markup.Djot.Table, "A table.", [nodes: [], attributes: []]},
  {Markup.Djot.TableRow, "A table row.", [head: false, nodes: [], attributes: []]},
  {Markup.Djot.TableCell,
   "A table cell. `alignment` is `:unspecified`, `:left`, `:center`, or `:right`.",
   [alignment: :unspecified, head: false, nodes: [], attributes: []]},
  {Markup.Djot.Caption, "A table caption.", [nodes: [], attributes: []]},
  {Markup.Djot.Footnote, "A footnote definition.", [label: "", nodes: [], attributes: []]},
  {Markup.Djot.LinkDefinition, "A reference link definition. Not rendered.",
   [label: "", url: "", attributes: []]},
  {Markup.Djot.CodeBlock, "A fenced code block.", [language: "", literal: "", attributes: []]},
  {Markup.Djot.RawBlock, "A raw block (```` ```=format ````). Only `html` is rendered.",
   [format: "", literal: "", attributes: []]},
  {Markup.Djot.ThematicBreak, "A thematic break (`<hr>`).", [attributes: []]}
]

inline = [
  {Markup.Djot.Text, "Plain text.", [literal: ""]},
  {Markup.Djot.Span, "A `[text]{attrs}` span.", [nodes: [], attributes: []]},
  {Markup.Djot.Emphasis, "Emphasis (`_x_`).", [nodes: [], attributes: []]},
  {Markup.Djot.Strong, "Strong emphasis (`*x*`).", [nodes: [], attributes: []]},
  {Markup.Djot.Mark, "Highlighted text (`{=x=}`).", [nodes: [], attributes: []]},
  {Markup.Djot.Insert, "Inserted text (`{+x+}`).", [nodes: [], attributes: []]},
  {Markup.Djot.Delete, "Deleted text (`{-x-}`).", [nodes: [], attributes: []]},
  {Markup.Djot.Superscript, "Superscript (`^x^`).", [nodes: [], attributes: []]},
  {Markup.Djot.Subscript, "Subscript (`~x~`).", [nodes: [], attributes: []]},
  {Markup.Djot.Link,
   "A link. `link_type` is `:inline`, `:reference`, `:unresolved`, `:autolink`, or `:email`.",
   [url: "", link_type: :inline, nodes: [], attributes: []]},
  {Markup.Djot.Image, "An image; `nodes` are the alt text. `link_type` as in `Markup.Djot.Link`.",
   [url: "", link_type: :inline, nodes: [], attributes: []]},
  {Markup.Djot.Verbatim, "Inline code.", [literal: "", attributes: []]},
  {Markup.Djot.Math, "Inline (`$`x``) or display (`$$`x``) math.",
   [display: false, literal: "", attributes: []]},
  {Markup.Djot.RawInline, "Raw inline content (`` `x`{=format} ``). Only `html` is rendered.",
   [format: "", literal: "", attributes: []]},
  {Markup.Djot.FootnoteReference, "A footnote reference (`[^label]`).", [label: ""]},
  {Markup.Djot.Symbol, "A symbol (`:name:`), rendered as `:name:`.", [name: ""]},
  {Markup.Djot.SmartPunctuation,
   "Smart punctuation. `kind` is `:left_single_quote`, `:right_single_quote`, `:left_double_quote`, `:right_double_quote`, `:ellipsis`, `:en_dash`, or `:em_dash`.",
   [kind: :ellipsis]},
  {Markup.Djot.NonBreakingSpace, "A non-breaking space (`\\ `).", []},
  {Markup.Djot.SoftBreak, "A soft line break.", []},
  {Markup.Djot.HardBreak, "A hard line break.", []},
  {Markup.Djot.Raw,
   "Raw HTML written verbatim. Never produced by the parser; for plugins (see `Markup.safe_html/2`).",
   [literal: ""]}
]

kinds = %{
  Markup.Djot.Text => :text,
  Markup.Djot.Strong => :strong,
  Markup.Djot.Emphasis => :emphasis,
  Markup.Djot.Delete => :strikethrough,
  Markup.Djot.Verbatim => :code,
  Markup.Djot.CodeBlock => :code_block,
  Markup.Djot.Link => :link,
  Markup.Djot.Image => :image,
  Markup.Djot.Heading => :heading,
  Markup.Djot.Paragraph => :paragraph,
  Markup.Djot.List => :list,
  Markup.Djot.ListItem => :list_item,
  Markup.Djot.TaskListItem => :list_item,
  Markup.Djot.Blockquote => :block_quote,
  Markup.Djot.Table => :table,
  Markup.Djot.TableRow => :table_row,
  Markup.Djot.TableCell => :table_cell,
  Markup.Djot.ThematicBreak => :thematic_break,
  Markup.Djot.SoftBreak => :soft_break,
  Markup.Djot.HardBreak => :hard_break,
  Markup.Djot.Raw => :raw
}

for {module, doc, fields} <- block ++ inline do
  defmodule module do
    @moduledoc doc <> "\n\nFields: `#{inspect(Keyword.keys(fields))}`."
    use Markup.Node,
      children: if(Keyword.has_key?(fields, :nodes), do: [:nodes], else: []),
      kind: kinds[module]

    defstruct fields
    @type t :: %__MODULE__{}
  end
end
