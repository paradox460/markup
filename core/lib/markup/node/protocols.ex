defmodule Markup.Node.Protocols do
  @moduledoc false
  # Enumerable walks a document or node in pre-order, root included. Every
  # `use Markup.Node` module delegates its Enumerable `reduce/3` here.

  def reduce(node, acc, fun), do: do_reduce([node], acc, fun)

  defp do_reduce(_, {:halt, acc}, _fun), do: {:halted, acc}
  defp do_reduce(stack, {:suspend, acc}, fun), do: {:suspended, acc, &do_reduce(stack, &1, fun)}
  defp do_reduce([], {:cont, acc}, _fun), do: {:done, acc}

  defp do_reduce([node | rest], {:cont, acc}, fun) do
    do_reduce(Markup.Node.children(node) ++ rest, fun.(node, acc), fun)
  end
end
