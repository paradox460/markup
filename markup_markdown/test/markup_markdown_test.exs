defmodule Markup.MarkdownTest do
  use ExUnit.Case, async: true
  use Markup

  import Phoenix.Component

  alias Markup.Document
  alias Markup.Markdown.{Heading, Text}

  defp to_s(rendered), do: rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  test "registers itself" do
    assert :markdown in Markup.languages()
    assert Markup.formats(:markdown) == [:html, :xml, :markdown]
  end

  test "to_html" do
    assert Markup.to_html!("# Hello", language: :markdown) == "<h1>Hello</h1>\n"

    assert Markup.to_html!("**x**", language: :markdown) == "<p><strong>x</strong></p>\n"
  end

  test "edit round-trip" do
    doc =
      "# Hello *world*"
      |> Markup.parse_document!(language: :markdown)
      |> Document.update_nodes(:text, &%{&1 | literal: String.upcase(&1.literal)})

    assert Markup.to_html!(doc) == "<h1>HELLO <em>WORLD</em></h1>\n"
  end

  test "access" do
    doc = Markup.parse_document!("# Hello\n\ntext", language: :markdown)

    assert [%Heading{level: 1, nodes: [%Text{literal: "Hello"}]}] = doc[:heading]
    assert [%Heading{}] = doc[%Heading{level: 1}]
    assert doc[%Heading{level: 2}] == nil
    assert [%Text{literal: "Hello"}, %Text{literal: "text"}] = doc[Text]
  end

  test "nodes mirror the comrak structs" do
    assert Map.keys(%Markup.Markdown.CodeBlock{}) |> Enum.sort() ==
             Map.keys(%MDExNative.Comrak.CodeBlock{}) |> Enum.sort()

    assert Markup.Markdown.Paragraph.__markup_children__() == [:nodes]
    assert Markup.Markdown.Text.__markup_children__() == []
  end

  test "built nodes render" do
    doc =
      Document.wrap(
        [%Markup.Markdown.Paragraph{nodes: [%Text{literal: "built"}]}],
        :markdown
      )

    assert Markup.to_html!(doc) == "<p>built</p>\n"
    assert Markup.convert!(doc, :markdown) == "built\n"
  end

  test "convert to markdown" do
    doc = Markup.parse_document!("Hello   *world*\n===", language: :markdown)
    assert Markup.convert!(doc, :markdown) == "# Hello   *world*\n"

    assert Markup.convert!("* a\n* b", :markdown, language: :markdown) == "- a\n- b\n"
  end

  test "convert to xml" do
    xml = Markup.convert!("# Hello", :xml, language: :markdown)
    assert xml =~ ~s(<document xmlns="http://commonmark.org/xml/1.0">)
    assert xml =~ ~s(<heading level="1">)

    doc = Markup.parse_document!("# Hello", language: :markdown)
    assert Markup.convert!(doc, :xml) == xml
  end

  test "unsupported format" do
    assert {:error, %Markup.Error{reason: {:unsupported_format, :markdown, :ansi}}} =
             Markup.convert("x", :ansi, language: :markdown)
  end

  test "options merge and validate" do
    src = "~~gone~~"
    assert Markup.to_html!(src, language: :markdown) == "<p>~~gone~~</p>\n"

    assert Markup.to_html!(src, language: :markdown, extension: [strikethrough: true]) ==
             "<p><del>gone</del></p>\n"

    doc = Markup.new(language: :markdown, extension: [strikethrough: true])
    doc = Document.put_options(doc, extension: [table: true])
    assert Document.get_option(doc, :extension)[:strikethrough]
    assert Document.get_option(doc, :extension)[:table]

    assert_raise NimbleOptions.ValidationError, fn ->
      Markup.new(language: :markdown, extension: [nope: true])
    end

    assert_raise NimbleOptions.ValidationError, fn ->
      Markup.new(language: :markdown, extension: [header_ids: "x"])
    end
  end

  test "sanitize removes script" do
    src = "<script>alert(1)</script>\n\n**b**"
    opts = [language: :markdown, render: [unsafe: true]]

    assert Markup.to_html!(src, opts) =~ "<script>"

    html = Markup.to_html!(src, [sanitize: []] ++ opts)
    refute html =~ "script"
    refute html =~ "alert"
    assert html =~ "<p><strong>b</strong></p>"

    doc = Markup.parse_document!(src, opts)
    assert Markup.to_html!(doc, sanitize: []) == html

    assert Markup.to_html!(src, [sanitize: [rm_tags: ["strong"]]] ++ opts) =~ "<p>b</p>"
  end

  test "sanitize defaults cover the shared schema" do
    assert Markup.Markdown.default_sanitize_options() |> Keyword.keys() |> Enum.sort() ==
             Markup.Sanitize.schema() |> Keyword.keys() |> Enum.sort()

    NimbleOptions.validate!(Markup.Markdown.default_sanitize_options(), Markup.Sanitize.schema())
  end

  test "safe_html" do
    assert Markup.safe_html("<script>x</script><p>a</p>", language: :markdown) == "<p>a</p>"

    assert Markup.safe_html("<custom>a</custom>",
             language: :markdown,
             sanitize: [add_tags: ["custom"]]
           ) == "<custom>a</custom>"

    assert Markup.safe_html("<b>{x}</b>", language: :markdown, sanitize: nil, escape: true) ==
             "&lt;b&gt;{x}&lt;&#x2f;b&gt;"

    assert Markup.safe_html("<b>{x}</b>", language: :markdown, heex: true) ==
             "<b>&lbrace;x&rbrace;</b>"

    assert Markup.safe_html(~s(<p class="a b">x</p>),
             language: :markdown,
             sanitize: [add_allowed_classes: %{"p" => ["a"]}]
           ) == ~s(<p class="a">x</p>)
  end

  test "fast path equals tree path" do
    corpus = [
      "# Title\n\nSome *emph*, **strong**, `code` and [a link](https://example.com \"t\").\n",
      "- a\n- b\n  - nested\n\n1. one\n2. two\n",
      "> quote\n>\n> > nested\n",
      "```elixir\ndefmodule A do\n  def a, do: %{b: 1}\nend\n```\n",
      "| a | b |\n|:--|--:|\n| 1 | 2 |\n",
      "~~strike~~ and https://autolink.example.com\n",
      "- [x] done\n- [ ] todo\n",
      "Footnote[^1].\n\n[^1]: The note.\n",
      "Hard  \nbreak\n\n---\n\n<div>raw</div>\n",
      "Setext\n======\n\n![img](a.png)\n"
    ]

    opts = [
      language: :markdown,
      extension: [
        strikethrough: true,
        table: true,
        autolink: true,
        tasklist: true,
        footnotes: true
      ],
      render: [unsafe: true]
    ]

    for src <- corpus, format <- [:html, :xml] do
      fast = Markup.convert!(src, format, opts)
      tree = src |> Markup.parse_document!(opts) |> Markup.convert!(format)
      assert fast == tree, "#{format} mismatch for #{inspect(src)}"
    end
  end

  test "plugins run on the tree path" do
    plugin = fn doc ->
      Document.append_steps(doc,
        shout:
          &Document.update_nodes(&1, :text, fn t -> %{t | literal: String.upcase(t.literal)} end)
      )
    end

    assert Markup.to_html!("hi", language: :markdown, plugins: [plugin]) == "<p>HI</p>\n"
  end

  test "parse errors are returned" do
    assert {:error, %MDExNative.SyntaxHighlightError{}} =
             Markup.to_html("```elixir\n1\n```\n",
               language: :markdown,
               syntax_highlight: [engine: :syntect]
             )
  end

  test "stream" do
    result =
      ["# Hel", "lo\n\nPara", "graph\n"]
      |> Markup.stream(language: :markdown)
      |> Enum.map(fn {id, doc} -> {id, Markup.to_html!(doc)} end)

    assert result == [
             {0, "<h1>Hel</h1>\n"},
             {0, "<h1>Hello</h1>\n"},
             {1, "<p>Para</p>\n"},
             {1, "<p>Paragraph</p>\n"}
           ]
  end

  test "sigil" do
    assert ~MU"# a"markdownHTML == "<h1>a</h1>\n"
    assert ~MU"# a"markdownMD == "# a\n"
    assert %Document{language: Markup.Markdown, nodes: [%Heading{}]} = ~MU"# a"markdown
  end

  describe "heex" do
    test "~MU HEEX renders expressions and components" do
      assigns = %{name: "Ann"}

      html =
        to_s(~MU"""
        Hi {@name}

        <.link href="/x">go</.link>
        """markdownHEEX)

      assert html =~ "Hi Ann"
      assert html =~ ~s(<a href="/x">go</a>)
    end

    test "to_heex with assigns and code braces" do
      html =
        "Hello {@who} `{code}`"
        |> Markup.to_heex!(language: :markdown, assigns: %{who: "W"})
        |> to_s()

      assert html == "<p>Hello W <code>&lbrace;code&rbrace;</code></p>"

      html = "```elixir\n%{a: 1}\n```\n" |> Markup.to_heex!(language: :markdown) |> to_s()
      assert html =~ "%&lbrace;a: 1&rbrace;"
    end

    test "documents" do
      doc =
        "<.link href=\"/d\">{@label}</.link>"
        |> Markup.parse_document!(language: :markdown, extension: [phoenix_heex: true])
        |> Document.assign(:label, "doc")

      assert to_s(Markup.to_heex!(doc)) =~ ~s(<a href="/d">doc</a>)
    end

    test "sanitize is rejected" do
      assert {:error, %Markup.Error{reason: :sanitize_unsupported_in_heex}} =
               Markup.to_heex("x", language: :markdown, sanitize: [])
    end
  end
end
