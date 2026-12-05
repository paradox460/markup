defmodule MarkupTest do
  use ExUnit.Case, async: false

  alias Markup.Document
  alias Markup.Plain.{Paragraph, Text}

  describe "language resolution" do
    test "the single installed language is used without language:" do
      assert Markup.languages() == [:plain]
      assert Markup.to_html!("a\n\nb") == "<p>a</p>\n<p>b</p>\n"
      assert Markup.new().language == Markup.Plain
    end

    test "no languages installed" do
      previous = Application.get_env(:markup, :languages)
      Application.put_env(:markup, :languages, [])

      try do
        assert_raise Markup.Error, ~r/no markup language installed/, fn -> Markup.to_html("x") end
        assert %Markup.Error{reason: :no_languages} = catch_error(Markup.new())
      after
        Application.put_env(:markup, :languages, previous)
      end
    end

    test "unknown language" do
      assert %Markup.Error{reason: {:unknown_language, :nope}} =
               catch_error(Markup.to_html("x", language: :nope))
    end

    test "a document's language cannot be contradicted" do
      doc = Markup.parse_document!("x")
      assert Markup.to_html!(doc, language: :plain) == "<p>x</p>\n"

      assert_raise ArgumentError, "language cannot change after new/1", fn ->
        Document.put_options(doc, language: :other)
      end
    end
  end

  test "unsupported formats" do
    assert {:error, %Markup.Error{reason: {:unsupported_format, :plain, :xml}}} =
             Markup.convert("x", :xml)

    assert Markup.convert!("a\n\nb", :plain_text) == "a\n\nb"
    assert Markup.formats(:plain) == [:html, :plain_text]
  end

  describe "options" do
    test "language options deep-merge and validate" do
      doc = Markup.new(render: [upcase: true])
      assert Document.get_option(doc, :render) == [upcase: true]
      assert Markup.to_html!("hi", render: [upcase: true]) == "<p>HI</p>\n"

      assert_raise NimbleOptions.ValidationError, fn -> Markup.new(render: [upcase: 1]) end
    end

    test "unknown options raise" do
      assert_raise ArgumentError, "unknown option :nope", fn -> Markup.new(nope: 1) end
    end

    test "sanitize merges over the language defaults" do
      doc = Markup.new(sanitize: [rm_tags: ["b"]])
      sanitize = Document.get_option(doc, :sanitize)
      assert sanitize[:tags] == ~w(p b)
      assert sanitize[:rm_tags] == ["b"]
      assert doc |> Document.put_options(sanitize: nil) |> Document.get_option(:sanitize) == nil
    end
  end

  describe "pipeline" do
    defmodule ShoutPlugin do
      alias Markup.Document

      def attach(doc, opts) do
        doc
        |> Document.register_options([:shout])
        |> Document.put_options(opts)
        |> Document.append_steps(shout: &shout/1)
      end

      defp shout(doc) do
        if Document.get_option(doc, :shout),
          do: Document.update_nodes(doc, :text, &%{&1 | literal: String.upcase(&1.literal)}),
          else: doc
      end
    end

    test "plugins register options and run steps" do
      assert Markup.to_html!("hi", plugins: [{ShoutPlugin, shout: true}]) == "<p>HI</p>\n"
      assert Markup.to_html!("hi", shout: true, plugins: [ShoutPlugin]) == "<p>HI</p>\n"
      assert Markup.to_html!("hi", plugins: [ShoutPlugin]) == "<p>hi</p>\n"
    end

    test "halt/1 stops later steps" do
      html =
        Markup.new(source: "hi")
        |> Document.append_steps(stop: &Document.halt/1, boom: fn _ -> raise "not reached" end)
        |> Markup.to_html!()

      assert html == "<p>hi</p>\n"
    end

    test "halt/2 returns the exception" do
      doc =
        Markup.new(source: "hi")
        |> Document.append_steps(fail: &Document.halt(&1, %RuntimeError{message: "nope"}))

      assert {:error, %RuntimeError{message: "nope"}} = Markup.to_html(doc)
    end
  end

  describe "access and traversal" do
    setup do
      %{doc: Markup.parse_document!("one\n\ntwo")}
    end

    test "by atom, struct pattern, module, and index", %{doc: doc} do
      assert Enum.map(doc[:text], & &1.literal) == ["one", "two"]
      assert [%Text{literal: "two"}] = doc[%Text{literal: "two"}]
      assert [%Paragraph{}, %Paragraph{}] = doc[Paragraph]
      assert %Text{literal: "one"} = doc[2]
      assert doc[:missing] == nil
      assert [%Text{literal: "one"}] = hd(doc[:paragraph])[:text]
    end

    test "a kind atom matches nodes of that kind under any module name", %{doc: doc} do
      doc = Document.update_nodes(doc, %Text{literal: "two"}, &%Markup.Plain.Bold{nodes: [&1]})
      assert [%Markup.Plain.Bold{nodes: [%Text{literal: "two"}]}] = doc[:strong]
      assert Markup.Node.kind(%Markup.Plain.Bold{}) == :strong
      assert Markup.Node.kind(%Paragraph{}) == nil
      # Untagged nodes still match a kind atom by module name.
      assert [%Paragraph{}, %Paragraph{}] = doc[:paragraph]
    end

    test "an unknown kind is a compile error" do
      assert_raise ArgumentError, ~r/unknown node kind :bold/, fn ->
        defmodule BadKind do
          use Markup.Node, kind: :bold

          defstruct nodes: []
        end
      end
    end

    test "pop and get_and_update", %{doc: doc} do
      {popped, rest} = pop_in(doc[:paragraph])
      assert popped == %Paragraph{nodes: [%Text{literal: "one"}]}
      assert Markup.to_html!(rest) == "<p>two</p>\n"

      {old, doc} = get_and_update_in(doc[:text], &{&1.literal, %{&1 | literal: "1"}})
      assert old == "one"
      assert Markup.to_html!(doc) == "<p>1</p>\n<p>two</p>\n"
    end

    test "traverse_and_update removes nodes returning nil", %{doc: doc} do
      doc =
        Markup.traverse_and_update(doc, fn
          %Paragraph{nodes: [%Text{literal: "one"}]} -> nil
          node -> node
        end)

      assert Markup.to_html!(doc) == "<p>two</p>\n"
    end

    test "enumerable and collectable", %{doc: doc} do
      assert [%Document{}, %Paragraph{}, %Text{}, %Paragraph{}, %Text{}] = Enum.to_list(doc)
      doc = Enum.into([%Paragraph{nodes: [%Text{literal: "end"}]}], doc)
      assert Markup.to_html!(doc) == "<p>one</p>\n<p>two</p>\n<p>end</p>\n"
    end

    test "wrap" do
      doc = Document.wrap(%Paragraph{nodes: [%Text{literal: "w"}]}, :plain)
      assert Markup.to_html!(doc) == "<p>w</p>\n"
    end
  end

  test "stream emits changed blocks" do
    result = ["a", "b\n\nc"] |> Markup.stream() |> Enum.to_list()

    assert [{0, %Document{nodes: [%Paragraph{nodes: [%Text{literal: "a"}]}]}}, {0, d0}, {1, d1}] =
             result

    assert Markup.to_html!(d0) == "<p>ab</p>\n"
    assert Markup.to_html!(d1) == "<p>c</p>\n"
    assert Document.get_private(d1, :stream) == %{id: 1}

    assert_raise ArgumentError, "Markup.stream/2 does not accept :source", fn ->
      Markup.stream(["x"], source: "y")
    end

    assert_raise ArgumentError, "incomplete UTF-8 at end of markup stream", fn ->
      [<<0xC3>>] |> Markup.stream() |> Enum.to_list()
    end
  end

  describe "~MU sigil" do
    use Markup

    test "language and format modifiers" do
      assert ~MU"x"plainHTML == "<p>x</p>\n"
      assert ~MU"x"HTML == "<p>x</p>\n"
      assert ~MU"x"plainTEXT == "x"
      assert %Document{language: Markup.Plain, nodes: [%Paragraph{}]} = ~MU"x"plain
    end
  end

  describe "HEEx" do
    require Markup

    test "sanitize is rejected" do
      assert {:error, %Markup.Error{reason: :sanitize_unsupported_in_heex}} =
               Markup.to_heex("x", sanitize: [])
    end

    test "renders expressions with brace escaping" do
      rendered = Markup.to_heex!("a { b", assigns: %{})
      html = rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()
      assert html == "<p>a &lbrace; b</p>"
    end
  end

  test "safe_html" do
    assert Markup.safe_html("<a>&</a>", sanitize: nil, escape: true) == "&lt;a&gt;&amp;&lt;/a&gt;"

    assert Markup.safe_html("<pre>A{b}</pre>", sanitize: nil, heex: true) ==
             "<pre>A&lbrace;b&rbrace;</pre>"
  end

  describe "Markup.Sanitize.prepare/1" do
    test "nil stays nil" do
      assert Markup.Sanitize.prepare(nil) == nil
    end

    test "no allowed classes leaves options unchanged" do
      kw = [allowed_classes: %{}, add_allowed_classes: %{}, tag_attributes: %{"p" => ["class"]}]
      assert Markup.Sanitize.prepare(kw) == kw
    end

    test "drops class from tags with allowed classes" do
      kw =
        Markup.Sanitize.prepare(
          allowed_classes: %{"p" => ["a"]},
          add_allowed_classes: %{"span" => ["b"]},
          tag_attributes: %{"p" => ["class", "id"], "span" => ["class"], "div" => ["class"]},
          add_tag_attributes: %{"p" => ["class"]}
        )

      assert kw[:tag_attributes] == %{"p" => ["id"], "span" => [], "div" => ["class"]}
      assert kw[:add_tag_attributes] == %{"p" => []}
    end
  end
end
