defmodule Markup.Djot.DocumentTest do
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
        Document.update_nodes(doc, Markup.Djot.Text, &%{&1 | literal: String.upcase(&1.literal)})
      else
        doc
      end
    end
  end

  describe "pipeline" do
    test "plugins register options and run steps" do
      assert Markup.to_html!("hi", plugins: [{ShoutPlugin, shout: true}], language: :djot) ==
               "<p>HI</p>\n"

      assert Markup.to_html!("hi", plugins: [ShoutPlugin], language: :djot) == "<p>hi</p>\n"
    end

    test "plugins attach before other options in the same call" do
      assert Markup.to_html!("hi", shout: true, plugins: [ShoutPlugin], language: :djot) ==
               "<p>HI</p>\n"
    end

    test "unknown options raise" do
      assert_raise ArgumentError, "unknown option :nope", fn ->
        Markup.new(language: :djot) |> Document.put_options(nope: 1)
      end
    end

    test "halt stops later steps and the document still renders" do
      html =
        Markup.new(source: "hi", language: :djot)
        |> Document.append_steps(stop: &Document.halt/1, boom: fn _ -> raise "not reached" end)
        |> Markup.to_html!(language: :djot)

      assert html == "<p>hi</p>\n"
    end

    test "halt with an exception returns an error" do
      doc =
        Markup.new(source: "hi", language: :djot)
        |> Document.append_steps(fail: &Document.halt(&1, %RuntimeError{message: "nope"}))

      assert {:error, %RuntimeError{message: "nope"}} = Markup.to_html(doc, language: :djot)
    end

    test "mfa steps receive the document first" do
      doc =
        Markup.new(language: :djot)
        |> Document.append_steps(
          add: {Document, :put_node_in_document_root, [%Markup.Djot.Text{literal: "x"}, :bottom]}
        )
        |> Document.prepend_steps(first: {Document, :put_private, [:seen, true]})
        |> Document.run()

      assert doc.nodes == [%Markup.Djot.Text{literal: "x"}]
      assert Document.get_private(doc, :seen)
      assert doc.current_steps == []
    end

    test "options merge and validate" do
      doc =
        Markup.new(render: [renderer: :indented], language: :djot)
        |> Document.put_options(render: [indent_string: "  "])
        |> Document.assign(:a, 1)
        |> Document.assign(b: 2)

      assert Enum.sort(Document.get_option(doc, :render)) ==
               [indent_initial_level: 0, indent_string: "  ", renderer: :indented]

      assert Document.get_option(doc, :assigns) == %{a: 1, b: 2}

      assert_raise NimbleOptions.ValidationError, fn ->
        Document.put_options(doc, render: [renderer: :fancy])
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
  end

  describe "access and enumerable" do
    setup do
      %{doc: Markup.parse_document!("Hello *world* and *more*", language: :djot)}
    end

    test "fetch by module, atom, struct, and function", %{doc: doc} do
      assert [%Markup.Djot.Strong{}, %Markup.Djot.Strong{}] = doc[Markup.Djot.Strong]
      assert Enum.map(doc[:text], & &1.literal) == ["Hello ", "world", " and ", "more"]
      assert [%Markup.Djot.Text{literal: "more"}] = doc[%Markup.Djot.Text{literal: "more"}]
      assert [%Markup.Djot.Paragraph{}] = doc[&match?(%Markup.Djot.Paragraph{}, &1)]
      assert doc[Markup.Djot.Heading] == nil
      assert %Markup.Document{} = doc[0]
    end

    test "invalid selector raises", %{doc: doc} do
      assert_raise ArgumentError, "invalid selector: nil", fn -> doc[nil] end
    end

    test "pop removes the first match", %{doc: doc} do
      {popped, doc} = pop_in(doc[Markup.Djot.Strong])
      assert popped == %Markup.Djot.Strong{nodes: [%Markup.Djot.Text{literal: "world"}]}
      assert Markup.to_html!(doc, language: :djot) == "<p>Hello  and <strong>more</strong></p>\n"
    end

    test "get_and_update touches the first match", %{doc: doc} do
      {old, doc} =
        get_and_update_in(doc[Markup.Djot.Text], &{&1.literal, %{&1 | literal: "Bye "}})

      assert old == "Hello "

      assert Markup.to_html!(doc, language: :djot) ==
               "<p>Bye <strong>world</strong> and <strong>more</strong></p>\n"
    end

    test "enumerates pre-order including the root", %{doc: doc} do
      assert Enum.count(doc) == 8

      assert [
               %Markup.Document{},
               %Markup.Djot.Paragraph{},
               %Markup.Djot.Text{literal: "Hello "} | _
             ] =
               Enum.to_list(doc)
    end

    test "collectable appends nodes", %{doc: doc} do
      doc = Enum.into([%Markup.Djot.Paragraph{nodes: [%Markup.Djot.Text{literal: "end"}]}], doc)

      assert List.last(doc.nodes) == %Markup.Djot.Paragraph{
               nodes: [%Markup.Djot.Text{literal: "end"}]
             }
    end
  end
end
