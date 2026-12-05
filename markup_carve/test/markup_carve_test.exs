defmodule Markup.CarveTest do
  use ExUnit.Case, async: true

  doctest Markup.Carve
  doctest Markup.Carve.Attributes

  @corpus File.read!("test/fixtures/corpus.crv")

  describe "AST round trip" do
    for target <- [:html, :markdown, :plain_text, :ansi, :carve] do
      test "#{target}: rendering a parsed document matches rendering the source" do
        render = &Markup.convert(&1, unquote(target), language: :carve)
        assert {:ok, fast} = render.(@corpus)
        assert {:ok, ^fast} = render.(Markup.parse_document!(@corpus, language: :carve))
      end
    end

    test "invalid nodes return an error" do
      assert {:error, %Markup.Carve.Error{reason: {:invalid_node, %{not: :a_node}}}} =
               Markup.to_html(Markup.Document.wrap(%{not: :a_node}, :carve))
    end
  end

  describe "Markup.Carve.Raw" do
    setup do
      doc =
        Markup.Document.wrap(
          [
            %Markup.Carve.Raw{literal: "<x-block></x-block>"},
            %Markup.Carve.Paragraph{
              nodes: [%Markup.Carve.Text{literal: "a"}, %Markup.Carve.Raw{literal: "<i>b</i>"}]
            }
          ],
          :carve
        )

      %{doc: doc}
    end

    for opts <- [
          [],
          [render: [safe: true, allow_raw: true]],
          [render: [profile: :comment, allow_raw: true]]
        ] do
      test "renders verbatim in block and inline position with #{inspect(opts)}", %{doc: doc} do
        html = Markup.to_html!(doc, [language: :carve] ++ unquote(opts))
        assert html =~ "<x-block></x-block>"
        refute html =~ "<p><x-block>"
        assert html =~ "<p>a<i>b</i></p>"
        refute html =~ "carvexraw"
      end
    end

    for render <- [[safe: true], [profile: :comment], [profile: :full]] do
      test "is rejected with #{inspect(render)} unless allow_raw", %{doc: doc} do
        assert {:error, %Markup.Carve.Error{reason: :raw_not_allowed}} =
                 Markup.to_html(doc, language: :carve, render: unquote(render))
      end
    end

    test "is rejected when a plugin step adds it under a profile" do
      doc =
        Markup.new(language: :carve, source: "a", render: [profile: :comment])
        |> Markup.Document.append_steps(
          raw: fn doc ->
            Markup.Document.update_nodes(doc, Markup.Carve.Text, fn _ ->
              %Markup.Carve.Raw{literal: "<i>x</i>"}
            end)
          end
        )

      assert {:error, %Markup.Carve.Error{reason: :raw_not_allowed}} = Markup.to_html(doc)
    end

    test "is a raw html node in other outputs", %{doc: doc} do
      assert Markup.convert!(doc, :carve) ==
               "```=html\n<x-block></x-block>\n```\n\na`<i>b</i>`{=html}\n"
    end
  end

  describe "~MU sigil" do
    use Markup, language: :carve

    test "HTML modifier" do
      assert ~MU"*a*"carveHTML == "<p><strong>a</strong></p>"
      assert ~MU"*a*"HTML == "<p><strong>a</strong></p>"
    end

    test "no modifier returns a document" do
      assert %Markup.Document{language: Markup.Carve, nodes: [%Markup.Carve.Paragraph{}]} =
               ~MU"x"carve
    end

    test "other formats" do
      assert ~MU"/hi/ *there*"carveMD == "*hi* **there**\n"
      assert ~MU"#  Title"carveCARVE == "# Title\n"
    end
  end
end
