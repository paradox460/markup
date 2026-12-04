defmodule Markup.Djot.StreamTest do
  use ExUnit.Case, async: true

  test "emits changed blocks by id" do
    result =
      ["# Hel", "lo\n\nPara", "graph\n"]
      |> Markup.stream(language: :djot)
      |> Enum.map(fn {id, doc} -> {id, Markup.to_html!(doc, language: :djot)} end)

    assert result == [
             {0, "<h1 id=\"Hel\">Hel</h1>\n"},
             {0, "<h1 id=\"Hello\">Hello</h1>\n"},
             {1, "<p>Para</p>\n"},
             {1, "<p>Paragraph</p>\n"}
           ]
  end

  test "per-block documents carry their stream id" do
    plugin = fn doc ->
      Markup.Document.append_steps(doc,
        tag: fn d ->
          %{id: id} = Markup.Document.get_private(d, :stream)

          Markup.Document.put_node_in_document_root(
            d,
            %Markup.Djot.Raw{literal: "<b id=\"b-#{id}\"></b>"},
            :bottom
          )
        end
      )
    end

    assert ["a\n\nb"]
           |> Markup.stream(plugins: [plugin], language: :djot)
           |> Enum.map(fn {id, d} -> {id, Markup.to_html!(d, language: :djot)} end) == [
             {0, "<p>a</p>\n<b id=\"b-0\"></b>\n"},
             {1, "<p>b</p>\n<b id=\"b-1\"></b>\n"}
           ]
  end

  test "plugins attach once and run per block" do
    plugin = fn doc ->
      Markup.Document.append_steps(doc,
        up: fn d ->
          Markup.Document.update_nodes(
            d,
            Markup.Djot.Text,
            &%{&1 | literal: String.upcase(&1.literal)}
          )
        end
      )
    end

    assert [{0, doc}] =
             ["hi"] |> Markup.stream(plugins: [plugin], language: :djot) |> Enum.to_list()

    assert Markup.to_html!(doc, language: :djot) == "<p>HI</p>\n"
  end

  test "multi-byte characters split across chunks" do
    assert [{0, doc}] = [<<0xC3>>, <<0xA9>>] |> Markup.stream(language: :djot) |> Enum.to_list()
    assert doc[Markup.Djot.Text] == [%Markup.Djot.Text{literal: "é"}]
  end

  test "incomplete UTF-8 at the end raises" do
    assert_raise ArgumentError, "incomplete UTF-8 at end of markup stream", fn ->
      [<<0xC3>>] |> Markup.stream(language: :djot) |> Enum.to_list()
    end
  end

  test "rejects :source" do
    assert_raise ArgumentError, fn -> Markup.stream(["x"], source: "y", language: :djot) end
  end
end
