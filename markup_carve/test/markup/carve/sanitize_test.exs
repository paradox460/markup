defmodule Markup.Carve.SanitizeTest do
  use ExUnit.Case, async: true

  @default Markup.Carve.default_sanitize_options()

  test "default sanitize options cover the shared schema" do
    assert Enum.sort(Keyword.keys(@default)) == Enum.sort(Keyword.keys(Markup.Sanitize.schema()))
  end

  test "removes scripts and event handlers from raw html" do
    src = "```=html\n<script>x</script><b onclick=\"y\">hi</b>\n```\n"
    html = Markup.to_html!(src, language: :carve, render: [raw_html: true], sanitize: @default)
    assert html =~ "<b>hi</b>"
    refute html =~ "script"
    refute html =~ "onclick"
  end

  test "keeps carve footnotes, headings, and task lists" do
    src = "# T\n\nnote[^1]\n\n- [x] done\n\n[^1]: text\n"
    html = Markup.to_html!(src, language: :carve, sanitize: @default)
    assert html =~ ~s(<a id="fnref1" href="#fn1" role="doc-noteref")
    assert html =~ ~s(<li id="fn1">)
    assert html =~ ~s(<a href="#fnref1" role="doc-backlink" aria-label="Back to reference")
    assert html =~ ~s(<section id="T">)
    assert html =~ ~s(<section role="doc-endnotes" aria-label="Footnotes">)
    assert html =~ ~s(<li data-task-state="x" class="task">)
    assert html =~ ~s(type="checkbox")
    assert html =~ ~s(aria-label="done")
  end

  test "sanitize options merge over defaults" do
    html =
      Markup.to_html!("```=html\n<b>x</b>\n```\n",
        language: :carve,
        render: [raw_html: true],
        sanitize: [rm_tags: ["b"]]
      )

    refute html =~ "<b>"
  end

  test "invalid url_relative base is an error" do
    assert {:error, %Markup.Carve.Error{reason: "invalid url_relative base: " <> _}} =
             Markup.to_html("[a](b)",
               language: :carve,
               sanitize: [url_relative: {:rewrite_with_base, "not a url"}]
             )
  end

  test "safe_html" do
    assert Markup.safe_html("<a>&</a>", language: :carve, sanitize: nil, escape: true) ==
             "&lt;a&gt;&amp;&lt;/a&gt;"

    assert Markup.safe_html("<i onclick=x>a</i>", language: :carve) == "<i>a</i>"
  end

  test "allowed classes on a tag that allows class do not crash" do
    assert Markup.safe_html(~s(<p class="a b">x</p>),
             language: :carve,
             sanitize: [
               add_allowed_classes: %{"p" => ["a"]},
               add_tag_attributes: %{"p" => ["class"]}
             ]
           ) == ~s(<p class="a">x</p>)
  end
end
