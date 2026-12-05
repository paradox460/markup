defmodule Markup.Plain.Paragraph do
  @moduledoc false
  use Markup.Node

  defstruct nodes: []
end

defmodule Markup.Plain.Text do
  @moduledoc false
  use Markup.Node, children: [], kind: :text

  defstruct literal: ""
end

# A node that only declares a kind; nothing parses into it.
defmodule Markup.Plain.Bold do
  @moduledoc false
  use Markup.Node, kind: :strong

  defstruct nodes: []
end

defmodule Markup.Plain do
  @moduledoc false
  # A pure-Elixir test language: blank-line separated paragraphs of text.
  @behaviour Markup.Language

  alias Markup.Plain.{Paragraph, Text}

  @impl true
  def id, do: :plain

  @impl true
  def node_namespace, do: Markup.Plain

  @impl true
  def formats, do: [:html, :plain_text]

  @impl true
  def options_schema do
    [render: [type: :keyword_list, keys: [upcase: [type: :boolean, default: false]], default: []]]
  end

  @impl true
  def parse(source, _doc) do
    nodes =
      source
      |> String.split(~r/\n\s*\n/, trim: true)
      |> Enum.map(&%Paragraph{nodes: [%Text{literal: String.trim(&1)}]})

    {:ok, nodes}
  end

  @impl true
  def render(doc, :html, ctx) do
    upcase? = Markup.Document.get_option(doc, :render)[:upcase]

    html =
      Enum.map_join(doc.nodes, fn %Paragraph{nodes: nodes} ->
        text = Enum.map_join(nodes, & &1.literal)
        text = if upcase?, do: String.upcase(text), else: text
        "<p>" <> escape(text) <> "</p>\n"
      end)

    {:ok, if(ctx.heex, do: Markup.Sanitize.escape_braces(html), else: html)}
  end

  def render(doc, :plain_text, _ctx) do
    {:ok, Enum.map_join(doc.nodes, "\n\n", fn p -> Enum.map_join(p.nodes, & &1.literal) end)}
  end

  @impl true
  def default_sanitize_options, do: [tags: ~w(p b)]

  @impl true
  def safe_html(html, _sanitize, false), do: {:ok, html}
  def safe_html(html, _sanitize, true), do: {:ok, escape(html)}

  defp escape(text) do
    text
    |> String.replace("&", "&amp;")
    |> String.replace("<", "&lt;")
    |> String.replace(">", "&gt;")
  end
end
