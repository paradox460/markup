defmodule Markup.Carve.CarveOptionsTest do
  use ExUnit.Case, async: true

  test "the extension list matches the engine registry" do
    assert Markup.Carve.extensions() == Markup.Carve.Extensions.names()
  end

  describe "extensions" do
    test "options reach the engine" do
      assert Markup.to_html!("# A",
               language: :carve,
               extensions: [heading_permalinks: [symbol: "§"]]
             ) =~ "§"

      refute Markup.to_html!("# A", language: :carve) =~ "§"
    end

    test "apply to edited documents" do
      doc = Markup.parse_document!("# A", language: :carve)

      assert Markup.to_html!(doc,
               language: :carve,
               extensions: [heading_permalinks: [symbol: "§"]]
             ) =~
               "§"
    end

    test "invalid names and options raise" do
      assert_raise ArgumentError, ~r/unknown carve extension :nope/, fn ->
        Markup.new(language: :carve, extensions: [:nope])
      end

      assert_raise NimbleOptions.ValidationError, fn ->
        Markup.new(language: :carve, extensions: [tabs: [mode: :bogus]])
      end

      assert_raise NimbleOptions.ValidationError, fn ->
        Markup.new(language: :carve, extensions: [details: [x: 1]])
      end
    end
  end

  test "safe escapes raw html" do
    html = Markup.to_html!("`<b>x</b>`{=html}", language: :carve, render: [safe: true])
    refute html =~ "<b>x</b>"
    assert html =~ "&lt;b&gt;"
  end

  describe "profiles" do
    test "drop disallowed constructs" do
      refute Markup.to_html!("# Head", language: :carve, render: [profile: :comment]) =~ "<h1"

      refute Markup.to_html!(Markup.parse_document!("# Head", language: :carve),
               language: :carve,
               render: [profile: :comment]
             ) =~
               "<h1"
    end

    test "reject over-length input" do
      long = String.duplicate("a", 10_001)

      for input <- [long, Markup.parse_document!(long, language: :carve)] do
        assert {:error, %Markup.Carve.Error{reason: {:profile_violation, _}}} =
                 Markup.to_html(input, language: :carve, render: [profile: :minimal])
      end
    end
  end

  test "sections" do
    refute Markup.to_html!("# A\n\nb", language: :carve, render: [sections: false]) =~
             "<section"

    assert Markup.to_html!("# A\n\nb", language: :carve) =~ ~s(<section id="A">)
  end

  test "symbols" do
    assert Markup.to_html!("Ship :rocket:",
             language: :carve,
             render: [symbols: %{"rocket" => "🚀"}]
           ) =~ "🚀"
  end

  test "carve output writes canonical source" do
    assert "# Title\n" <> _ = Markup.convert!("#  Title\n\n/a/ *b*", :carve, language: :carve)
  end

  test "lint" do
    src = "{#orphan .cls}\n\n"

    assert [%Markup.Carve.LintWarning{rule: "unattached-block-attribute", line: 1} = w] =
             Markup.Carve.lint(src)

    assert binary_part(src, w.start_offset, w.end_offset - w.start_offset) == "{#orphan .cls}"
  end
end
