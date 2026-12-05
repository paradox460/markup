defmodule Markup.Node do
  @moduledoc """
  Turns a struct module into a markup node.

      defmodule MyLang.Strong do
        use Markup.Node, children: [:nodes], kind: :strong
        defstruct nodes: []
      end

  `:children` lists the fields holding child nodes, in document order (default
  `[:nodes]`). A field may hold a list of nodes, a single node, or `nil`.

  `:kind` tags the node with one of the language-neutral kinds in `kinds/0`, so
  a bare-atom selector like `:emphasis` finds it whatever the language calls the
  struct (`Markup.Markdown.Emph`, for example). Leave it off for nodes with no
  common counterpart. Nodes of the same kind share these fields where they have
  them: `nodes` (children), `literal` (text or source content) and `url` (link
  and image targets).

  `use Markup.Node` defines `__markup_children__/0` and `__markup_kind__/0`,
  and implements `Access` (see `Markup.Document`) and `Enumerable` (a pre-order
  walk, the node included).
  """

  @kinds [
    :text,
    :strong,
    :emphasis,
    :strikethrough,
    :code,
    :code_block,
    :link,
    :image,
    :heading,
    :paragraph,
    :list,
    :list_item,
    :block_quote,
    :table,
    :table_row,
    :table_cell,
    :thematic_break,
    :soft_break,
    :hard_break,
    :raw
  ]

  @typedoc "A language-neutral node kind; see `kinds/0`."
  @type kind ::
          :text
          | :strong
          | :emphasis
          | :strikethrough
          | :code
          | :code_block
          | :link
          | :image
          | :heading
          | :paragraph
          | :list
          | :list_item
          | :block_quote
          | :table
          | :table_row
          | :table_cell
          | :thematic_break
          | :soft_break
          | :hard_break
          | :raw

  @doc """
  The kinds a node can declare with `use Markup.Node, kind: ...`.

  `:code` is inline code and `:code_block` a fenced or indented block. `:raw`
  is the raw HTML node plugins build with `Markup.safe_html/2`.
  """
  @spec kinds() :: [kind()]
  def kinds, do: @kinds

  @doc """
  The node's kind, or `nil` if it doesn't declare one.

      Markup.Node.kind(%Markup.Djot.Delete{})
      #=> :strikethrough
  """
  @spec kind(term()) :: kind() | nil
  def kind(%module{}), do: kind_of(module)
  def kind(_), do: nil

  defmacro __using__(opts) do
    children = Keyword.get(opts, :children, [:nodes])
    kind = Keyword.get(opts, :kind)

    quote do
      use Markup.Document.Access

      @markup_children unquote(children)
      @markup_kind Markup.Node.__validate_kind__!(unquote(kind))

      @doc false
      def __markup_children__, do: @markup_children

      @doc false
      def __markup_kind__, do: @markup_kind

      defimpl Enumerable do
        def count(_), do: {:error, __MODULE__}
        def member?(_, _), do: {:error, __MODULE__}
        def slice(_), do: {:error, __MODULE__}
        defdelegate reduce(node, acc, fun), to: Markup.Node.Protocols
      end
    end
  end

  @doc false
  def __validate_kind__!(kind) when is_nil(kind) or kind in @kinds, do: kind

  def __validate_kind__!(kind),
    do:
      raise(
        ArgumentError,
        "unknown node kind #{inspect(kind)}; expected one of #{inspect(@kinds)}"
      )

  @doc false
  # Child fields of a node module: `__markup_children__/0`, `[:nodes]` for a
  # document, `[]` for anything else.
  @spec child_fields(module()) :: [atom()]
  def child_fields(Markup.Document), do: [:nodes]

  def child_fields(module) when is_atom(module) do
    if node_module?(module), do: module.__markup_children__(), else: []
  end

  defp kind_of(module), do: if(node_module?(module), do: module.__markup_kind__())

  defp node_module?(module) do
    function_exported?(module, :__markup_children__, 0) or
      (Code.ensure_loaded?(module) and function_exported?(module, :__markup_children__, 0))
  end

  @doc false
  # Children of a node in field order, flattened.
  @spec children(term()) :: [struct()]
  def children(%module{} = node) do
    Enum.flat_map(child_fields(module), fn field ->
      case Map.get(node, field) do
        nil -> []
        list when is_list(list) -> list
        child -> [child]
      end
    end)
  end

  def children(_), do: []
end
