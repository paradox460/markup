defmodule Markup.DjotTest do
  use ExUnit.Case, async: true

  doctest Markup.Djot
  doctest Markup.Djot.Attributes

  @test_doc """
  Hello world

  - List item

    - Indented list item

    - Another indented list item
  """

  @corpus """
  # Title

  Para with _e_ *s* {=m=} {+i+} {-d-} H~2~O x^2^ [sp]{.c} [link](http://a.b) <https://x.y>
  [ref][r] ![img](i.png) note[^1] `v` $`x` $$`y` :smile: "q" 'q' ... -- --- a\\ b\\
  hard

  [r]: http://ref.example

  [^1]: Footnote text.

  ## Sub

  - a
  - b

  a) one
  b) two

  - [ ] t1
  - [x] t2

  : term

    def

  | a | b |
  |:--|--:|
  | 1 | 2 |
  ^ cap

  > quote

  ::: warn
  div
  :::

  {#hr}
  ---

  ``` elixir
  code
  ```

  ```=html
  <b>raw</b>
  ```
  """

  describe "renderers" do
    test "default" do
      expected =
        "<p>Hello world</p>\n<ul>\n<li>\nList item\n<ul>\n<li>\n<p>Indented list item</p>\n</li>\n<li>\n<p>Another indented list item</p>\n</li>\n</ul>\n</li>\n</ul>\n"

      assert {:ok, ^expected} = Markup.to_html(@test_doc, language: :djot)
    end

    test "minified" do
      expected =
        "<p>Hello world</p><ul><li>List item<ul><li><p>Indented list item</p></li><li><p>Another indented list item</p></li></ul></li></ul>"

      assert {:ok, ^expected} =
               Markup.to_html(@test_doc, render: [renderer: :minified], language: :djot)
    end

    test "indented" do
      expected =
        "<p>Hello world</p>\n<ul>\n\t<li>\n\t\tList item\n\t\t<ul>\n\t\t\t<li>\n\t\t\t\t<p>Indented list item</p>\n\t\t\t</li>\n\t\t\t<li>\n\t\t\t\t<p>Another indented list item</p>\n\t\t\t</li>\n\t\t</ul>\n\t</li>\n</ul>\n"

      assert {:ok, ^expected} =
               Markup.to_html(@test_doc, render: [renderer: :indented], language: :djot)
    end

    test "indented with indent_string and indent_initial_level" do
      expected =
        "foofoo<p>Hello world</p>\nfoofoo<ul>\nfoofoofoo<li>\nfoofoofoofooList item\nfoofoofoofoo<ul>\nfoofoofoofoofoo<li>\nfoofoofoofoofoofoo<p>Indented list item</p>\nfoofoofoofoofoo</li>\nfoofoofoofoofoo<li>\nfoofoofoofoofoofoo<p>Another indented list item</p>\nfoofoofoofoofoo</li>\nfoofoofoofoo</ul>\nfoofoofoo</li>\nfoofoo</ul>\n"

      assert {:ok, ^expected} =
               Markup.to_html(@test_doc,
                 render: [renderer: :indented, indent_initial_level: 2, indent_string: "foo"],
                 language: :djot
               )
    end

    test "render options on a document" do
      doc = Markup.parse_document!("Hello World", language: :djot)

      assert Markup.to_html!(doc, render: [renderer: :minified], language: :djot) ==
               "<p>Hello World</p>"
    end
  end

  describe "AST round trip" do
    for renderer <- [:default, :minified, :indented] do
      test "#{renderer} renderer matches the source path" do
        opts = [render: [renderer: unquote(renderer)]]
        fast = Markup.to_html!(@corpus, [language: :djot] ++ opts)

        assert fast ==
                 Markup.to_html!(
                   Markup.parse_document!(@corpus, language: :djot),
                   [language: :djot] ++ opts
                 )

        assert fast =~ "<dl>"
        assert fast =~ ~s(<li id="fn1">)
      end
    end

    test "attribute values with backslashes survive" do
      src = ~S({title="a\\b\"c"}) <> "\npara\n"

      assert Markup.to_html!(src, language: :djot) ==
               Markup.to_html!(Markup.parse_document!(src, language: :djot), language: :djot)
    end

    test "invalid nodes return an error" do
      assert {:error, %Markup.Djot.Error{reason: "invalid djot node"}} =
               Markup.to_html(Markup.Document.wrap(%{not: :a_node}, :djot), language: :djot)
    end
  end

  test "parse shape" do
    assert [
             %Markup.Djot.Section{
               id: "Hi",
               nodes: [
                 %Markup.Djot.Heading{
                   level: 1,
                   has_section: true,
                   nodes: [%Markup.Djot.Text{literal: "Hi"}]
                 },
                 %Markup.Djot.Paragraph{
                   nodes: [
                     %Markup.Djot.Text{literal: "Hello "},
                     %Markup.Djot.Strong{nodes: [%Markup.Djot.Text{literal: "world"}]}
                   ]
                 }
               ]
             }
           ] = Markup.parse_document!("# Hi\n\nHello *world*", language: :djot).nodes
  end

  test "Markup.Djot.Raw renders verbatim in block and inline position" do
    doc =
      Markup.Document.wrap(
        [
          %Markup.Djot.Raw{literal: "<x-block></x-block>"},
          %Markup.Djot.Paragraph{
            nodes: [%Markup.Djot.Text{literal: "a"}, %Markup.Djot.Raw{literal: "<i>b</i>"}]
          }
        ],
        :djot
      )

    assert Markup.to_html!(doc, language: :djot) == "<x-block></x-block>\n<p>a<i>b</i></p>\n"
  end

  describe "~MU sigil" do
    use Markup, language: :djot

    test "HTML modifier" do
      assert ~MU"*a*"djotHTML == "<p><strong>a</strong></p>\n"
      assert ~MU"*a*"HTML == "<p><strong>a</strong></p>\n"
    end

    test "no modifier returns a document" do
      assert %Markup.Document{nodes: [%Markup.Djot.Paragraph{}]} = ~MU"x"djot
    end
  end
end
