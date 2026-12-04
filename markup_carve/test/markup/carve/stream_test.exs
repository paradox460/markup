defmodule Markup.Carve.StreamTest do
  use ExUnit.Case, async: true

  test "emits changed blocks by id" do
    result =
      ["# Hel", "lo\n\nPara", "graph\n"]
      |> Markup.stream(language: :carve)
      |> Enum.map(fn {id, doc} -> {id, Markup.to_html!(doc)} end)

    assert result == [
             {0, Markup.to_html!("# Hel", language: :carve)},
             {0, Markup.to_html!("# Hello", language: :carve)},
             {1, Markup.to_html!("Para", language: :carve)},
             {1, Markup.to_html!("Paragraph", language: :carve)}
           ]
  end

  test "per-block documents carry their stream id" do
    plugin = fn doc ->
      Markup.Document.append_steps(doc,
        tag: fn d ->
          %{id: id} = Markup.Document.get_private(d, :stream)

          Markup.Document.put_node_in_document_root(
            d,
            %Markup.Carve.Raw{literal: "<b id=\"b-#{id}\"></b>"},
            :bottom
          )
        end
      )
    end

    assert ["a\n\nb"]
           |> Markup.stream(language: :carve, plugins: [plugin])
           |> Enum.map(fn {id, d} -> {id, Markup.to_html!(d)} end) == [
             {0, "<p>a</p>\n<b id=\"b-0\"></b>"},
             {1, "<p>b</p>\n<b id=\"b-1\"></b>"}
           ]
  end

  test "plugins attach once and run per block" do
    plugin = fn doc ->
      Markup.Document.append_steps(doc,
        up: fn d ->
          Markup.Document.update_nodes(
            d,
            Markup.Carve.Text,
            &%{&1 | literal: String.upcase(&1.literal)}
          )
        end
      )
    end

    assert [{0, doc}] =
             ["hi"] |> Markup.stream(language: :carve, plugins: [plugin]) |> Enum.to_list()

    assert Markup.to_html!(doc) == "<p>HI</p>"
  end

  test "multi-byte characters split across chunks" do
    assert [{0, doc}] = [<<0xC3>>, <<0xA9>>] |> Markup.stream(language: :carve) |> Enum.to_list()
    assert doc[Markup.Carve.Text] == [%Markup.Carve.Text{literal: "é"}]
  end

  test "incomplete UTF-8 at the end raises" do
    assert_raise ArgumentError, "incomplete UTF-8 at end of markup stream", fn ->
      [<<0xC3>>] |> Markup.stream(language: :carve) |> Enum.to_list()
    end
  end

  test "rejects :source" do
    assert_raise ArgumentError, fn -> Markup.stream(["x"], language: :carve, source: "y") end
  end
end
