defmodule Markup.Carve.SanitizeTest do
  use ExUnit.Case, async: true

  @default Markup.Carve.default_sanitize_options()

  test "default sanitize options cover the shared schema" do
    assert Enum.sort(Keyword.keys(@default)) == Enum.sort(Keyword.keys(Markup.Sanitize.schema()))
  end

  # Every tag and attribute carve-rs generates for the spec's own examples (generated
  # markup, not attributes the source wrote) must survive the default sanitizer.
  # Unknown authored attributes like `{k=v}` are allowed to go; that's what the
  # allowlist is for.
  test "sanitizing keeps carve's own markup" do
    inputs = "test/fixtures/conformance-inputs.json" |> File.read!() |> JSON.decode!()

    lost =
      for src <- inputs["inputs"],
          direct = Markup.to_html!(src, language: :carve),
          sanitized = Markup.to_html!(src, language: :carve, sanitize: []),
          pair <- tag_attrs(direct) -- tag_attrs(sanitized),
          not authored?(pair, src),
          uniq: true,
          do: pair

    assert lost == []
  end

  test "figures keep their id and class" do
    src = "{#fig-dog .wide}\n![A dog](dog.png)\n^ A *good* dog.\n"

    assert Markup.to_html!(src, language: :carve, sanitize: []) ==
             Markup.to_html!(src, language: :carve)
  end

  defp tag_attrs(html) do
    for [_, tag, attrs] <-
          Regex.scan(~r/<([a-z][a-z0-9]*)((?:\s+[^\s=>]+(?:="[^"]*")?)*)\s*\/?>/, html),
        name <- [
          nil
          | Regex.scan(~r/\s+([^\s=>]+)(?:="[^"]*")?/, attrs, capture: [1]) |> List.flatten()
        ],
        uniq: true,
        do: {tag, name}
  end

  defp authored?({_tag, nil}, _src), do: false
  defp authored?({_tag, name}, src), do: name not in ~w(id class) and String.contains?(src, name)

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
    assert html =~ ~s(<li data-task-state="x" class="task" style="list-style: none">)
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
