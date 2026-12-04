defmodule Markup.Stream do
  @moduledoc false
  # Each chunk re-parses the whole buffer: reference links and footnotes
  # resolve document-wide, so a later chunk can change an earlier block.

  alias Markup.{Document, Languages}

  def stream(enumerable, opts \\ []) do
    if Keyword.has_key?(opts, :source) do
      raise ArgumentError, "Markup.stream/2 does not accept :source"
    end

    Stream.transform(
      enumerable,
      fn -> %{base: Markup.new(opts), buffer: "", pending: "", emitted: %{}} end,
      &reduce/2,
      &last/1,
      fn _ -> :ok end
    )
  end

  defp reduce(chunk, st) do
    {valid, pending} =
      case :unicode.characters_to_binary(st.pending <> chunk) do
        valid when is_binary(valid) -> {valid, ""}
        {:incomplete, valid, rest} -> {valid, rest}
        {:error, _, _} -> raise ArgumentError, "invalid UTF-8 in markup stream"
      end

    buffer = st.buffer <> valid
    blocks = blocks!(buffer, st.base)
    count = length(blocks)

    {changed, emitted} =
      blocks
      |> Enum.with_index()
      |> Enum.reduce({[], st.emitted}, fn {node, i}, {out, emitted} ->
        if Map.get(emitted, i) == node do
          {out, emitted}
        else
          {[{i, run(st.base, i, [node])} | out], Map.put(emitted, i, node)}
        end
      end)

    {removed, emitted} =
      emitted
      |> Enum.filter(fn {i, value} -> i >= count and value != :removed end)
      |> Enum.sort()
      |> Enum.reduce({[], emitted}, fn {i, _}, {out, emitted} ->
        {[{i, run(st.base, i, [])} | out], Map.put(emitted, i, :removed)}
      end)

    {Enum.reverse(changed) ++ Enum.reverse(removed),
     %{st | buffer: buffer, pending: pending, emitted: emitted}}
  end

  defp last(%{pending: ""} = st), do: {[], st}
  defp last(_st), do: raise(ArgumentError, "incomplete UTF-8 at end of markup stream")

  defp blocks!(buffer, %{language: language} = base) do
    result =
      if Languages.exports?(language, :stream_blocks, 2),
        do: language.stream_blocks(buffer, base),
        else: language.parse(buffer, base)

    case result do
      {:ok, nodes} -> nodes
      {:error, exception} -> raise exception
    end
  end

  defp run(base, id, nodes) do
    case Document.run(Document.put_private(%{base | nodes: nodes}, :stream, %{id: id})) do
      {_doc, exception} -> raise exception
      doc -> doc
    end
  end
end
