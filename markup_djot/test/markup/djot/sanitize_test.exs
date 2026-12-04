defmodule Markup.Djot.SanitizeTest do
  use ExUnit.Case, async: true

  @default Markup.Djot.default_sanitize_options()

  test "removes scripts and event handlers from raw html" do
    src = "```=html\n<script>x</script><b onclick=\"y\">hi</b>\n```\n"
    html = Markup.to_html!(src, sanitize: @default, language: :djot)
    assert html =~ "<b>hi</b>"
    refute html =~ "script"
    refute html =~ "onclick"
  end

  test "keeps djot footnotes, headings, and task lists" do
    src = "# T\n\nnote[^1]\n\n- [x] done\n\n[^1]: text\n"
    html = Markup.to_html!(src, sanitize: @default, language: :djot)
    assert html =~ ~s(id="fn1")
    assert html =~ ~s(href="#fn1")
    assert html =~ ~s(<section id="T">)
    assert html =~ ~s(type="checkbox")
  end

  test "sanitize options merge over defaults" do
    html =
      Markup.to_html!("```=html\n<b>x</b>\n```\n", sanitize: [rm_tags: ["b"]], language: :djot)

    refute html =~ "<b>"
  end

  test "invalid url_relative base is an error" do
    assert {:error, %Markup.Djot.Error{reason: "invalid url_relative base: " <> _}} =
             Markup.to_html("[a](b)",
               sanitize: [url_relative: {:rewrite_with_base, "not a url"}],
               language: :djot
             )
  end

  test "safe_html" do
    assert Markup.safe_html("<a>&</a>", sanitize: nil, escape: true, language: :djot) ==
             "&lt;a&gt;&amp;&lt;/a&gt;"

    assert Markup.safe_html("<i onclick=x>a</i>", language: :djot) == "<i>a</i>"
  end

  test "allowed classes on a tag that allows class do not crash" do
    assert Markup.safe_html(~s(<p class="a b">x</p>),
             language: :djot,
             sanitize: [
               add_allowed_classes: %{"p" => ["a"]},
               add_tag_attributes: %{"p" => ["class"]}
             ]
           ) == ~s(<p class="a">x</p>)

    assert Markup.to_html!("::: a\nx\n:::\n",
             language: :djot,
             sanitize: [add_allowed_classes: %{"div" => ["a"]}]
           ) == "<div class=\"a\">\n<p>x</p>\n</div>\n"
  end
end
