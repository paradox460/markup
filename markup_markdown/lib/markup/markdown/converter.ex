defmodule Markup.Markdown.Converter do
  @moduledoc """
  Converts between `MDExNative.Comrak` structs and `Markup.Markdown` nodes.

  Ported from `MDEx.ComrakConverter` by Leandro Pereira (MIT,
  https://github.com/leandrocp/mdex).
  """

  # Fields that hold other convertible values.
  @nested [:nodes, :sourcepos, :attrs, :columns]

  @doc "Converts comrak nodes (or a list of them) to `Markup.Markdown` nodes."
  @spec to_markup(term()) :: term()
  def to_markup(value), do: convert(value, :to_markup)

  @doc "Wraps `Markup.Markdown` nodes in a `%MDExNative.Comrak.Document{}`."
  @spec to_comrak([struct()]) :: MDExNative.Comrak.Document.t()
  def to_comrak(nodes) when is_list(nodes),
    do: %MDExNative.Comrak.Document{nodes: convert_list(nodes, :to_comrak)}

  defp convert(nodes, direction) when is_list(nodes), do: convert_list(nodes, direction)

  # One clause per node type and direction. When the node has exactly the
  # fields of the target struct, which is the case for every node built by the
  # matching mdex_native, it is converted by swapping its `__struct__` and the
  # nested fields in a single map update. Otherwise `struct/2` keeps only the
  # fields the target knows about and defaults the rest.
  for name <- Markup.Markdown.Nodes.names() ++ [:Sourcepos, :Attributes],
      {source, target, direction} <- [
        {Module.concat(MDExNative.Comrak, name), Module.concat(Markup.Markdown, name),
         :to_markup},
        {Module.concat(Markup.Markdown, name), Module.concat(MDExNative.Comrak, name), :to_comrak}
      ] do
    source_keys = source |> struct() |> Map.keys() |> Enum.sort()
    target_keys = target |> struct() |> Map.keys() |> Enum.sort()

    if source_keys == target_keys do
      node = Macro.var(:node, __MODULE__)
      key_patterns = for key <- source_keys, key != :__struct__, do: {key, Macro.var(:_, nil)}
      pattern = {:%{}, [], [{:__struct__, source} | key_patterns]}
      nested = Enum.filter(@nested, &(&1 in source_keys))

      updates =
        for key <- nested,
            do: {key, quote(do: convert(unquote(node).unquote(key), unquote(direction)))}

      body = {:%{}, [], [{:|, [], [node, [{:__struct__, target} | updates]]}]}

      defp convert(unquote(pattern) = unquote(node), unquote(direction))
           when map_size(unquote(node)) == unquote(length(source_keys)),
           do: unquote(body)
    end

    defp convert(%unquote(source){} = node, unquote(direction)) do
      fields =
        Enum.reduce(unquote(@nested), Map.from_struct(node), fn key, fields ->
          case fields do
            %{^key => value} -> %{fields | key => convert(value, unquote(direction))}
            _ -> fields
          end
        end)

      struct(unquote(target), fields)
    end
  end

  defp convert(%module{}, _direction),
    do: raise(ArgumentError, "cannot convert #{inspect(module)}")

  defp convert(value, _direction), do: value

  defp convert_list([node | rest], direction),
    do: [convert(node, direction) | convert_list(rest, direction)]

  defp convert_list([], _direction), do: []
end
