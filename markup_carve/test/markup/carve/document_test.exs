defmodule Markup.Carve.DocumentTest do
  use ExUnit.Case, async: true

  alias Markup.Document

  defmodule ShoutPlugin do
    alias Markup.Document

    def attach(doc, opts) do
      doc
      |> Document.register_options([:shout])
      |> Document.put_options(opts)
      |> Document.append_steps(shout: &shout/1)
    end

    defp shout(doc) do
      if Document.get_option(doc, :shout) do
        Document.update_nodes(doc, Markup.Carve.Text, &%{&1 | literal: String.upcase(&1.literal)})
      else
        doc
      end
    end
  end

  describe "pipeline" do
    test "plugins register options and run steps" do
      assert Markup.to_html!("hi", language: :carve, plugins: [{ShoutPlugin, shout: true}]) ==
               "<p>HI</p>"

      assert Markup.to_html!("hi", language: :carve, plugins: [ShoutPlugin]) == "<p>hi</p>"
    end

    test "plugins attach before other options in the same call" do
      assert Markup.to_html!("hi", language: :carve, shout: true, plugins: [ShoutPlugin]) ==
               "<p>HI</p>"
    end

    test "unknown options raise" do
      assert_raise ArgumentError, "unknown option :nope", fn ->
        Markup.new(language: :carve) |> Document.put_options(nope: 1)
      end
    end

    test "halt stops later steps and the document still renders" do
      html =
        Markup.new(language: :carve, source: "hi")
        |> Document.append_steps(stop: &Document.halt/1, boom: fn _ -> raise "not reached" end)
        |> Markup.to_html!()

      assert html == "<p>hi</p>"
    end

    test "halt with an exception returns an error" do
      doc =
        Markup.new(language: :carve, source: "hi")
        |> Document.append_steps(fail: &Document.halt(&1, %RuntimeError{message: "nope"}))

      assert {:error, %RuntimeError{message: "nope"}} = Markup.to_html(doc)
    end

    test "mfa steps receive the document first" do
      doc =
        Markup.new(language: :carve)
        |> Document.append_steps(
          add: {Document, :put_node_in_document_root, [%Markup.Carve.Text{literal: "x"}, :bottom]}
        )
        |> Document.prepend_steps(first: {Document, :put_private, [:seen, true]})
        |> Document.run()

      assert doc.nodes == [%Markup.Carve.Text{literal: "x"}]
      assert Document.get_private(doc, :seen)
      assert doc.current_steps == []
    end

    test "options merge and validate" do
      doc =
        Markup.new(language: :carve, render: [raw_html: true], parse: [positions: true])
        |> Document.put_options(render: [sections: false])
        |> Document.put_options(parse: [heading_ids: :ascii])
        |> Document.assign(:a, 1)
        |> Document.assign(b: 2)

      render = Document.get_option(doc, :render)
      assert render[:raw_html] == true
      assert render[:sections] == false
      assert render[:mode] == :interactive

      assert Enum.sort(Document.get_option(doc, :parse)) ==
               [heading_ids: :ascii, positions: true]

      assert Document.get_option(doc, :assigns) == %{a: 1, b: 2}

      assert_raise NimbleOptions.ValidationError, fn ->
        Document.put_options(doc, render: [mode: :fancy])
      end

      doc = Document.put_options(doc, syntax_highlight: [engine: :syntect, opts: [theme: "x"]])
      doc = Document.put_options(doc, syntax_highlight: [opts: [pre_class: "p"]])

      assert Enum.sort(Document.get_option(doc, :syntax_highlight)) == [
               engine: :syntect,
               opts: [theme: "x", pre_class: "p"]
             ]

      assert doc
             |> Document.put_options(syntax_highlight: nil)
             |> Document.get_option(:syntax_highlight) == nil
    end

    test "extensions merge by name" do
      doc =
        Markup.new(
          language: :carve,
          extensions: [:table_of_contents, heading_permalinks: [symbol: "#"]]
        )
        |> Document.put_options(extensions: [:spoiler, heading_permalinks: [symbol: "§"]])

      assert Document.get_option(doc, :extensions) ==
               [table_of_contents: [], heading_permalinks: [symbol: "§"], spoiler: []]
    end
  end

  describe "access and enumerable" do
    setup do
      %{doc: Markup.parse_document!("Hello *world* and *more*", language: :carve)}
    end

    test "fetch by module, atom, struct, and function", %{doc: doc} do
      assert [%Markup.Carve.Strong{}, %Markup.Carve.Strong{}] = doc[Markup.Carve.Strong]
      assert Enum.map(doc[:text], & &1.literal) == ["Hello ", "world", " and ", "more"]
      assert [%Markup.Carve.Text{literal: "more"}] = doc[%Markup.Carve.Text{literal: "more"}]
      assert [%Markup.Carve.Paragraph{}] = doc[&match?(%Markup.Carve.Paragraph{}, &1)]
      assert doc[Markup.Carve.Heading] == nil
      assert %Markup.Document{} = doc[0]
    end

    test "invalid selector raises", %{doc: doc} do
      assert_raise ArgumentError, "invalid selector: nil", fn -> doc[nil] end
    end

    test "pop removes the first match", %{doc: doc} do
      {popped, doc} = pop_in(doc[Markup.Carve.Strong])
      assert popped == %Markup.Carve.Strong{nodes: [%Markup.Carve.Text{literal: "world"}]}
      assert Markup.to_html!(doc) == "<p>Hello  and <strong>more</strong></p>"
    end

    test "get_and_update touches the first match", %{doc: doc} do
      {old, doc} =
        get_and_update_in(doc[Markup.Carve.Text], &{&1.literal, %{&1 | literal: "Bye "}})

      assert old == "Hello "

      assert Markup.to_html!(doc) ==
               "<p>Bye <strong>world</strong> and <strong>more</strong></p>"
    end

    test "enumerates pre-order including the root", %{doc: doc} do
      assert Enum.count(doc) == 8

      assert [
               %Markup.Document{},
               %Markup.Carve.Paragraph{},
               %Markup.Carve.Text{literal: "Hello "} | _
             ] =
               Enum.to_list(doc)
    end

    test "collectable appends nodes", %{doc: doc} do
      doc =
        Enum.into([%Markup.Carve.Paragraph{nodes: [%Markup.Carve.Text{literal: "end"}]}], doc)

      assert List.last(doc.nodes) ==
               %Markup.Carve.Paragraph{nodes: [%Markup.Carve.Text{literal: "end"}]}
    end
  end

  describe "single-node child fields" do
    setup do
      %{doc: Markup.parse_document!("![a](b.png)\n^ cap\n", language: :carve)}
    end

    test "access reaches a caption and its image", %{doc: doc} do
      assert [%Markup.Carve.Image{url: "b.png"}] = doc[Markup.Carve.Image]
      assert [%Markup.Carve.Caption{}] = doc[Markup.Carve.Caption]
    end

    test "a caption can be removed", %{doc: doc} do
      doc =
        Markup.traverse_and_update(doc, fn
          %Markup.Carve.Caption{} -> nil
          node -> node
        end)

      assert [%Markup.Carve.Paragraph{caption: nil}] = doc.nodes
    end
  end
end
