defmodule Markup.Carve.AST do
  @moduledoc false
  # Codec between carve's 2.0 tree JSON (spec-data/ast-schema.json in carve-rs)
  # and the node structs in lib/markup/carve/nodes.ex. Elixir recursion is
  # heap-backed, so trees nested to carve's container cap are safe here.

  alias Markup.Carve.{Attributes, Error, Nodes, Pos}

  @ast_version "2.0"

  # The inline node types of the 2.0 schema (a paragraph's children).
  @inline_types ~w(abbreviation autolink caption_number citation_group code comment
    critic_comment delete emphasis footnote_ref hard_break highlight image inline_extension
    inline_footnote insert link literal_inline math mention non_breaking_space raw_inline ruby
    small_caps smart_punctuation snippet_use soft_break span strike strong subscript
    superscript symbol tag text underline xref)

  @pos_keys %{
    "startLine" => :start_line,
    "endLine" => :end_line,
    "startColumn" => :start_column,
    "endColumn" => :end_column,
    "startOffset" => :start_offset,
    "endOffset" => :end_offset,
    "file" => :file
  }
  @pos_fields Map.new(@pos_keys, fn {k, v} -> {v, k} end)

  @token_prefix "carvexraw"

  ## Decoding

  @spec decode(binary()) :: {:ok, [struct()]} | {:error, Error.t()}
  def decode(json) when is_binary(json) do
    case JSON.decode(json) do
      {:ok, %{"type" => "document"} = root} ->
        {:ok, decode_list(Map.get(root, "children", []))}

      {:ok, other} ->
        error({:invalid_ast_root, other})

      {:error, reason} ->
        error({:invalid_json, reason})
    end
  catch
    {:carve_ast, reason} -> error(reason)
  end

  defp decode_list(list) when is_list(list), do: Enum.map(list, &decode_node/1)
  defp decode_list(other), do: throw({:carve_ast, {:invalid_ast_value, other}})

  defp decode_node(%{"type" => type} = map) do
    module = Nodes.module_for(type) || throw({:carve_ast, {:unknown_ast_type, type}})
    fields = Nodes.spec(module).fields

    Enum.reduce(map, struct(module), fn
      {"type", _}, node ->
        node

      {key, value}, node ->
        case Elixir.List.keyfind(fields, key, 1) do
          {field, _, kind} -> Map.put(node, field, decode_value(kind, value))
          nil -> throw({:carve_ast, {:unknown_ast_field, type, key}})
        end
    end)
  end

  defp decode_node(other), do: throw({:carve_ast, {:invalid_ast_value, other}})

  defp decode_value(_kind, nil), do: nil
  defp decode_value(kind, list) when kind in [:blocks, :inlines], do: decode_list(list)
  defp decode_value(:block, map), do: decode_node(map)

  defp decode_value(:attrs, m) do
    %Attributes{
      id: m["id"],
      classes: m["classes"] || [],
      key_values: Enum.map(m["keyValues"] || [], fn [k, v] -> {k, v} end)
    }
  end

  defp decode_value(:pos, m) do
    Enum.reduce(m, %Pos{}, fn {k, v}, pos ->
      case @pos_keys do
        %{^k => field} -> Map.put(pos, field, v)
        _ -> throw({:carve_ast, {:unknown_ast_field, "pos", k}})
      end
    end)
  end

  defp decode_value(:slots, slots) when is_map(slots) do
    slots
    |> Enum.sort_by(&elem(&1, 0))
    |> Enum.map(fn {name, nodes} -> %Markup.Carve.Slot{name: name, nodes: decode_list(nodes)} end)
  end

  defp decode_value(_kind, value), do: value

  ## Encoding

  @spec encode([struct()], atom(), boolean()) ::
          {:ok, binary(), %{String.t() => String.t()}} | {:error, Error.t()}
  def encode(nodes, target, heex?) do
    state = %{
      html?: target == :html,
      heex?: heex? and target == :html,
      nonce: Base.encode16(:crypto.strong_rand_bytes(8), case: :lower),
      next: 0,
      raws: %{}
    }

    {children, state} = encode_list(nodes, :blocks, state)
    root = %{"type" => "document", "astVersion" => @ast_version, "children" => children}
    {:ok, JSON.encode!(root), state.raws}
  catch
    {:carve_ast, reason} -> error(reason)
  end

  defp encode_list(nodes, kind, state) when is_list(nodes),
    do: Enum.map_reduce(nodes, state, &encode_node(&1, kind, &2))

  defp encode_list(other, _kind, _state), do: throw({:carve_ast, {:invalid_node, other}})

  defp encode_node(%Markup.Carve.Raw{literal: html}, kind, %{html?: true} = state),
    do: placeholder(html, kind, state)

  defp encode_node(%Markup.Carve.Raw{literal: html}, :inlines, state),
    do: {%{"type" => "raw_inline", "format" => "html", "value" => html}, state}

  # A raw block's value ends in a line break (carve-rs refuses to write one
  # that doesn't).
  defp encode_node(%Markup.Carve.Raw{literal: html}, _kind, state) do
    html = if String.ends_with?(html, "\n"), do: html, else: html <> "\n"
    {%{"type" => "raw_block", "format" => "html", "value" => html}, state}
  end

  defp encode_node(%mod{format: "heex", literal: content}, kind, %{heex?: true} = state)
       when mod in [Markup.Carve.RawInline, Markup.Carve.RawBlock],
       do: placeholder(content, kind, state)

  # A highlighted, captioned code block (see Markup.Carve.SyntaxHighlight): carve-rs
  # writes the figure and caption around a placeholder, and `restore/2` swaps its
  # `<pre>` for the highlighted HTML.
  defp encode_node(
         %Markup.Carve.CodeBlock{literal: %Markup.Carve.Raw{literal: html}} = block,
         kind,
         %{html?: true} = state
       ) do
    {token, state} = token(html, state)
    encode_node(%{block | literal: token}, kind, state)
  end

  defp encode_node(%module{} = node, _kind, state) do
    case Nodes.spec(module) do
      %{type: type, fields: fields} -> encode_fields(node, type, fields, state)
      nil -> throw({:carve_ast, {:invalid_node, node}})
    end
  end

  defp encode_node(other, _kind, _state), do: throw({:carve_ast, {:invalid_node, other}})

  defp encode_fields(node, type, fields, state) do
    Enum.reduce(fields, {%{"type" => type}, state}, fn {field, key, kind}, {map, state} ->
      case Map.fetch!(node, field) do
        nil ->
          {map, state}

        value ->
          case encode_value(kind, value, state) do
            {:skip, state} -> {map, state}
            {encoded, state} -> {Map.put(map, key, encoded), state}
          end
      end
    end)
  end

  defp encode_value(kind, list, state) when kind in [:blocks, :inlines],
    do: encode_list(list, kind, state)

  defp encode_value(:block, %_{} = node, state), do: encode_node(node, :block, state)
  defp encode_value(:block, other, _state), do: throw({:carve_ast, {:invalid_node, other}})

  defp encode_value(:attrs, %Attributes{} = attrs, state) do
    if Attributes.empty?(attrs) do
      {:skip, state}
    else
      map =
        [
          {"id", attrs.id, nil},
          {"classes", attrs.classes, []},
          {"keyValues", Enum.map(attrs.key_values, fn {k, v} -> [k, v] end), []}
        ]
        |> Enum.reject(fn {_, value, empty} -> value == empty end)
        |> Map.new(fn {key, value, _} -> {key, value} end)

      {map, state}
    end
  end

  defp encode_value(:pos, %Pos{} = pos, state) do
    map =
      for {field, key} <- @pos_fields,
          value = Map.fetch!(pos, field),
          value != nil,
          into: %{},
          do: {key, value}

    {map, state}
  end

  defp encode_value(:slots, slots, state) do
    Enum.reduce(slots, {%{}, state}, fn %Markup.Carve.Slot{name: name, nodes: nodes},
                                        {map, state} ->
      {encoded, state} = encode_list(nodes, slot_kind(nodes), state)
      {Map.put(map, name, encoded), state}
    end)
  end

  defp encode_value(_kind, value, state), do: {value, state}

  # Slot content is blocks or inlines; the raw placeholders need to know which.
  defp slot_kind([%module{} | _]) do
    case Nodes.spec(module) do
      %{type: type} when type in @inline_types -> :inlines
      _ -> :blocks
    end
  end

  defp slot_kind(_), do: :blocks

  defp placeholder(html, kind, state) do
    {token, state} = token(html, state)
    text = %{"type" => "text", "value" => token}

    node =
      if kind == :inlines, do: text, else: %{"type" => "paragraph", "children" => [text]}

    {node, state}
  end

  defp token(html, state) do
    token = @token_prefix <> state.nonce <> "x" <> Integer.to_string(state.next) <> "x"
    {token, %{state | next: state.next + 1, raws: Map.put(state.raws, token, html)}}
  end

  @doc false
  # Puts the HTML recorded by `encode/3` back in place of its placeholders.
  @spec restore(String.t(), %{String.t() => String.t()}) :: String.t()
  def restore(html, raws) when raws == %{}, do: html

  def restore(html, raws) do
    prefix = raws |> Map.keys() |> hd() |> binary_part(0, 25)
    lookup = fn _, token, _ -> Map.fetch!(raws, token) end

    html =
      Regex.replace(
        ~r/<pre(?:\s[^>]*)?><code(?:\s[^>]*)?>(#{prefix}x(\d+)x)\s*<\/code><\/pre>/,
        html,
        lookup
      )

    html =
      Regex.replace(~r/<p(?:\s[^>]*)?>\s*(#{prefix}x(\d+)x)\s*<\/p>/, html, lookup)

    Regex.replace(~r/(#{prefix}x(\d+)x)/, html, lookup)
  end

  defp error(reason),
    do: {:error, %Error{reason: reason, message: "invalid carve document: #{inspect(reason)}"}}
end
