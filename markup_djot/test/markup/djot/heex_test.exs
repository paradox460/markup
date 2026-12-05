defmodule Markup.Djot.HEExTest do
  use ExUnit.Case, async: true
  use Markup, language: :djot

  import Phoenix.Component

  alias Markup.Djot.HEEx.Preprocessor

  defp to_s(rendered), do: rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary()

  describe "preprocessor" do
    test "inline expressions" do
      assert Preprocessor.rewrite("a {@x} b") == "a `{@x}`{=heex} b"
      assert Preprocessor.rewrite("a {@m[\"}\"]} b") == "a `{@m[\"}\"]}`{=heex} b"
      assert Preprocessor.rewrite("a <%= 1 %> b") == "a `<%= 1 %>`{=heex} b"

      assert Preprocessor.rewrite("a <.icon name=\"x\" /> b") ==
               "a `<.icon name=\"x\" />`{=heex} b"
    end

    test "djot attribute and span syntax is untouched" do
      for src <- [
            "[a]{.c}",
            "{=m=}",
            "`{@x}`",
            "{#id}",
            "{key=v}",
            "{_e_}",
            "a { b",
            "\\{@x}",
            "{% c %}"
          ] do
        assert Preprocessor.rewrite(src) == src
      end
    end

    test "block constructs become raw heex blocks" do
      assert Preprocessor.rewrite("text\n<.card title=\"a>b\">\nbody\n</.card>\n") ==
               "text\n\n```=heex\n<.card title=\"a>b\">\n```\n\nbody\n\n```=heex\n</.card>\n```\n\n"
    end

    test "backticks inside constructs widen the fence" do
      assert Preprocessor.rewrite("a {@x <> \"`\"} b") == "a ``{@x <> \"`\"}``{=heex} b"
      assert Preprocessor.rewrite("a <%= \"`\" %> b `x`") == "a ``<%= \"`\" %>``{=heex} b `x`"
    end

    test "fenced code is untouched" do
      src = "```\n<.card>{@x}\n```\n~~~~\n{@y}\n~~~~\n"
      assert Preprocessor.rewrite(src) == src
    end
  end

  describe "~MU HEEX" do
    test "renders expressions and components" do
      assigns = %{name: "Ann"}

      html =
        to_s(~MU"""
        Hi {@name}

        <.link href="/x">go</.link>
        """djotHEEX)

      assert html =~ "Hi Ann"
      assert html =~ ~s(<a href="/x">go</a>)
    end
  end

  describe "to_heex" do
    test "assigns and text braces" do
      # Literal braces render as entities, which browsers display as `{`.
      assert "a { b" |> Markup.to_heex!(assigns: %{}, language: :djot) |> to_s() ==
               "<p>a &lbrace; b</p>"

      html =
        "Hello {@who} `{code}`"
        |> Markup.to_heex!(assigns: %{who: "W"}, language: :djot)
        |> to_s()

      assert html == "<p>Hello W <code>&lbrace;code&rbrace;</code></p>"
    end

    test "highlighted code escapes braces" do
      html =
        "``` elixir\n%{a: 1}\n```\n"
        |> Markup.to_heex!(syntax_highlight: [engine: :syntect], language: :djot)
        |> to_s()

      assert html =~ "%&lbrace;"
      assert html =~ "&rbrace;"
    end

    test "sanitize is rejected" do
      assert {:error, %Markup.Error{reason: :sanitize_unsupported_in_heex}} =
               Markup.to_heex("x",
                 sanitize: Markup.Djot.default_sanitize_options(),
                 language: :djot
               )
    end

    test "documents" do
      doc = Markup.parse_document!("x", language: :djot) |> Markup.Document.assign(:y, 1)
      assert to_s(Markup.to_heex!(doc, language: :djot)) == "<p>x</p>"
    end

    test "steps see :heex and can emit brace-safe raw html" do
      plugin = fn doc ->
        Markup.Document.append_steps(doc,
          diagram: fn doc ->
            heex? = Markup.Document.get_private(doc, :heex, false)

            Markup.Document.update_nodes(
              doc,
              %Markup.Djot.CodeBlock{language: "diagram"},
              fn block ->
                literal =
                  Markup.safe_html(block.literal,
                    sanitize: nil,
                    escape: true,
                    heex: heex?,
                    language: :djot
                  )

                %Markup.Djot.Raw{literal: ~s(<pre class="diagram">#{literal}</pre>)}
              end
            )
          end
        )
      end

      src = "``` diagram\nA{yes}-->B\n```\n"
      html = src |> Markup.to_heex!(plugins: [plugin], language: :djot) |> to_s()
      assert html == ~s(<pre class="diagram">A&lbrace;yes&rbrace;--&gt;B\n</pre>)

      assert Markup.to_html!(src, plugins: [plugin], language: :djot) ==
               ~s(<pre class="diagram">A{yes}--&gt;B\n</pre>\n)
    end
  end
end
