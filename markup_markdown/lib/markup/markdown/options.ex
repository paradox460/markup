defmodule Markup.Markdown.Options do
  @moduledoc false
  # Option schemas copied from MDEx.Document v0.15.1 (MIT, Leandro Pereira,
  # https://github.com/leandrocp/mdex). Adapted: the deprecated
  # `extension: [header_ids: ...]` is dropped, `type_spec:` entries are removed,
  # and `syntax_highlight: [opts: ...]` has no schema default (the Lumis
  # default formatter is applied in `Markup.Markdown`, as MDEx does, so a
  # `:syntect` engine without `:opts` gets none).

  @extension_options_schema [
    strikethrough: [
      type: :boolean,
      default: false,
      doc:
        "Enables the [strikethrough extension](https://github.github.com/gfm/#strikethrough-extension-) from the GFM spec."
    ],
    tagfilter: [
      type: :boolean,
      default: false,
      doc:
        "Enables the [tagfilter extension](https://github.github.com/gfm/#disallowed-raw-html-extension-) from the GFM spec."
    ],
    table: [
      type: :boolean,
      default: false,
      doc:
        "Enables the [table extension](https://github.github.com/gfm/#tables-extension-) from the GFM spec."
    ],
    grid_table: [
      type: :boolean,
      default: false,
      doc:
        "Enables [Pandoc-style grid tables](https://comrak.ee/extensions/grid-table.html), whose cells hold blocks and can span columns and rows. See `Markup.Markdown.GridTable`."
    ],
    autolink: [
      type: :boolean,
      default: false,
      doc:
        "Enables the [autolink extension](https://github.github.com/gfm/#autolinks-extension-) from the GFM spec."
    ],
    tasklist: [
      type: :boolean,
      default: false,
      doc:
        "Enables the [task list extension](https://github.github.com/gfm/#task-list-items-extension-) from the GFM spec."
    ],
    superscript: [
      type: :boolean,
      default: false,
      doc: "Enables the superscript Comrak extension."
    ],
    header_id_prefix: [
      type: {:or, [:string, nil]},
      default: nil,
      doc: "Enables the header IDs Comrak extension, with the given ID prefix."
    ],
    header_id_prefix_in_href: [
      type: :boolean,
      default: false,
      doc:
        "When enabled alongside `header_id_prefix`, the prefix is also applied to the `href` anchor in the generated link."
    ],
    footnotes: [
      type: :boolean,
      default: false,
      doc: "Enables the footnotes extension per cmark-gfm"
    ],
    inline_footnotes: [
      type: :boolean,
      default: false,
      doc: "Enables inline footnotes with ^[footnote content] syntax"
    ],
    description_lists: [
      type: :boolean,
      default: false,
      doc: "Enables the description lists extension."
    ],
    front_matter_delimiter: [
      type: {:or, [:string, nil]},
      default: nil,
      doc: "Enables the front matter extension."
    ],
    multiline_block_quotes: [
      type: :boolean,
      default: false,
      doc: "Enables the multiline block quotes extension."
    ],
    alerts: [
      type: :boolean,
      default: false,
      doc: "Enables GitHub style alerts."
    ],
    ofm_callouts: [
      type: :boolean,
      default: false,
      doc:
        "Enables Obsidian callouts with arbitrary types, metadata, Markdown titles, and fold markers. Takes precedence over alerts; folding behavior requires application CSS/JavaScript."
    ],
    ofm_comments: [
      type: :boolean,
      default: false,
      doc:
        "Enables Obsidian `%%` comments. Like Obsidian, rendered output (HTML, Slack, and Delta) omits them; Markdown output and the document tree (AST, JSON, and XML) keep them."
    ],
    ofm_block_ids: [
      type: :boolean,
      default: false,
      doc:
        "Enables [Obsidian block identifiers](https://comrak.ee/extensions/ofm-block-ids.html): a trailing `^name` becomes a `Markup.Markdown.BlockId`, and HTML renders it as `id=\"^name\"` on the block it ends."
    ],
    math_dollars: [
      type: :boolean,
      default: false,
      doc: "Enables math using dollar syntax."
    ],
    math_dollars_block: [
      type: :boolean,
      default: false,
      doc:
        "With `:math_dollars`, parses lines between `$$` fences as a [display math block](https://comrak.ee/extensions/math-dollars-block.html), `Markup.Markdown.MathBlock`, instead of a paragraph of inline math."
    ],
    math_latex: [
      type: :boolean,
      default: false,
      doc: "Enables math using LaTeX-style `\(...)` and `\[...]` delimiters."
    ],
    math_code: [
      type: :boolean,
      default: false,
      doc:
        "Enables the [math code extension](https://github.github.com/gfm/#math-code) from the GFM spec."
    ],
    shortcodes: [
      type: :boolean,
      default: false,
      doc: "Phrases wrapped inside of ':' blocks will be replaced with emojis."
    ],
    wikilinks_title_after_pipe: [
      type: :boolean,
      default: false,
      doc: "Enables wikilinks using title after pipe syntax."
    ],
    wikilinks_title_before_pipe: [
      type: :boolean,
      default: false,
      doc: "Enables wikilinks using title before pipe syntax."
    ],
    wikilinks_ignore_embeds: [
      type: :boolean,
      default: false,
      doc:
        "Leaves `![[url]]` embeds as literal text while still parsing ordinary wikilinks. Requires one of the wikilink title options."
    ],
    underline: [
      type: :boolean,
      default: false,
      doc: "Enables underlines using double underscores."
    ],
    subscript: [
      type: :boolean,
      default: false,
      doc: "Enables subscript text using single tildes."
    ],
    spoiler: [
      type: :boolean,
      default: false,
      doc: "Enables spoilers using double vertical bars."
    ],
    greentext: [
      type: :boolean,
      default: false,
      doc:
        "Requires at least one space after a > character to generate a blockquote, and restarts blockquote nesting across unique lines of input."
    ],
    subtext: [
      type: :boolean,
      default: false,
      doc: "Enables Discord-style subtext using curly braces with hyphens: {-text-}."
    ],
    highlight: [
      type: :boolean,
      default: false,
      doc:
        "Enables the highlight extension using double equals ==highlighted text== (wraps text in <mark> tags)."
    ],
    insert: [
      type: :boolean,
      default: false,
      doc:
        "Enables the insert extension using double plus ++inserted text++ (wraps text in <ins> tags)."
    ],
    image_url_rewriter: [
      type: {:or, [:string, nil]},
      default: nil,
      doc: """
        Wraps embedded image URLs using a string template.

        Example:

        Given this image `![alt text](http://unsafe.com/image.png)` and this rewriter:

          image_url_rewriter: "https://example.com?url={@url}"

        Renders `<p><img src="https://example.com?url=http://unsafe.com/image.png" alt="alt text" /></p>`

        Notes:

        - Assign `@url` is always passed to the template.
        - Function callback is not supported, only string templates.
          Transform the Document AST for more complex cases.
      """
    ],
    link_url_rewriter: [
      type: {:or, [:string, nil]},
      default: nil,
      doc: """
        Wraps link URLs using a string template.

        Example:

        Given this link `[my link](http://unsafe.example.com/bad)` and this rewriter:

          link_url_rewriter: "https://safe.example.com/norefer?url={@url}"

        Renders `<p><a href="https://safe.example.com/norefer?url=http://unsafe.example.com/bad">my link</a></p>`

        Notes:

        - Assign `@url` is always passed to the template.
        - Function callback is not supported, only string templates.
          Transform the Document AST for more complex cases.
      """
    ],
    cjk_friendly_emphasis: [
      type: :boolean,
      default: false,
      doc:
        "Recognizes many emphasis that appear in CJK contexts but are not recognized by plain CommonMark."
    ],
    header_attributes: [
      type: :boolean,
      default: false,
      doc: "Enables attributes on headings."
    ],
    fenced_code_attributes: [
      type: :boolean,
      default: false,
      doc: "Enables attributes on fenced code blocks."
    ],
    inline_code_attributes: [
      type: :boolean,
      default: true,
      doc: "Enables attributes on inline code spans."
    ],
    link_attributes: [
      type: :boolean,
      default: false,
      doc: "Enables attributes on links and images."
    ],
    phoenix_heex: [
      type: :boolean,
      default: false,
      doc: "Enables Phoenix HEEx components and expressions."
    ],
    block_directive: [
      type: :boolean,
      default: false,
      doc:
        "Enables the container block directive extension. Uses `:::info` syntax to create `<div class=\"info\">` blocks."
    ]
  ]

  @parse_options_schema [
    smart: [
      type: :boolean,
      default: false,
      doc: "Punctuation (quotes, full-stops and hyphens) are converted into 'smart' punctuation."
    ],
    default_info_string: [
      type: {:or, [:string, nil]},
      default: nil,
      doc: "The default info string for fenced code blocks."
    ],
    relaxed_tasklist_matching: [
      type: :boolean,
      default: false,
      doc:
        "Whether or not a simple `x` or `X` is used for tasklist or any other symbol is allowed."
    ],
    relaxed_autolinks: [
      type: :boolean,
      default: true,
      doc:
        "Relax parsing of autolinks, allow links to be detected inside brackets and allow all url schemes. It is intended to allow a very specific type of autolink detection, such as `[this http://and.com that]` or `{http://foo.com}`, on a best can basis."
    ],
    ignore_setext: [
      type: :boolean,
      default: false,
      doc: "Ignore setext headings in input."
    ],
    tasklist_in_table: [
      type: :boolean,
      default: false,
      doc: "Parse a tasklist item if it's the only content of a table cell."
    ],
    leave_footnote_definitions: [
      type: :boolean,
      default: false,
      doc: "Leave footnote definitions inline instead of moving them to the end of the document."
    ],
    escaped_char_spans: [
      type: :boolean,
      default: false,
      doc: "Wrap escaped characters in a <span> to allow any post-processing to recognize them."
    ],
    sourcepos_chars: [
      type: :boolean,
      default: false,
      doc:
        "Convert byte-based columns in Sourcepos to character-based columns, so that multi-byte UTF-8 characters occupy one column instead of multiple."
    ]
  ]

  @render_options_schema [
    hardbreaks: [
      type: :boolean,
      default: false,
      doc:
        "[Soft line breaks](http://spec.commonmark.org/0.27/#soft-line-breaks) in the input translate into hard line breaks in the output."
    ],
    github_pre_lang: [
      type: :boolean,
      default: false,
      doc: "GitHub-style `<pre lang=\"xyz\">` is used for fenced code blocks with info tags."
    ],
    full_info_string: [
      type: :boolean,
      default: false,
      doc: "Enable full info strings for code blocks."
    ],
    width: [
      type: :integer,
      default: 0,
      doc: "The wrap column when outputting CommonMark."
    ],
    unsafe: [
      type: :boolean,
      default: false,
      doc: "Allow rendering of raw HTML and potentially dangerous links."
    ],
    escape: [
      type: :boolean,
      default: false,
      doc: "Escape raw HTML instead of clobbering it."
    ],
    list_style: [
      type: {:in, [:dash, :plus, :star]},
      default: :dash,
      doc: """
      Set the type of [bullet list marker](https://spec.commonmark.org/0.30/#bullet-list-marker) to use.
      Either one of `:dash`, `:plus`, or `:star`.
      """
    ],
    sourcepos: [
      type: :boolean,
      default: false,
      doc: "Include source position attributes in HTML and XML output."
    ],
    attributes: [
      type: :boolean,
      default: false,
      doc: """
      With `:unsafe`, render the attributes parsed by `:header_attributes`, `:fenced_code_attributes`,
      `:inline_code_attributes`, and `:link_attributes` on headings, code blocks (on the `<pre>`), code spans,
      links, and images. Without it, `:unsafe` renders them on links, images, and highlighted code spans only.
      Attributes can run script like raw HTML can, so sanitize the output of untrusted input.
      """
    ],
    escaped_char_spans: [
      type: :boolean,
      default: false,
      doc: "Wrap escaped characters in a `<span>` to allow any post-processing to recognize them."
    ],
    ignore_empty_links: [
      type: :boolean,
      default: false,
      doc: "Ignore empty links in input."
    ],
    gfm_quirks: [
      type: :boolean,
      default: false,
      doc: "Enables GFM quirks in HTML output which break CommonMark compatibility."
    ],
    prefer_fenced: [
      type: :boolean,
      default: false,
      doc: "Prefer fenced code blocks when outputting CommonMark."
    ],
    figure_with_caption: [
      type: :boolean,
      default: false,
      doc: "Render the image as a figure element with the title as its caption."
    ],
    tasklist_classes: [
      type: :boolean,
      default: false,
      doc:
        "Add classes to the output of the tasklist extension. This allows tasklists to be styled."
    ],
    ol_width: [
      type: :integer,
      default: 1,
      doc:
        "Render ordered list with a minimum marker width. Having a width lower than 3 doesn't do anything."
    ],
    experimental_minimize_commonmark: [
      type: :boolean,
      default: false,
      doc: """
      Minimise escapes used in CommonMark output (`-t commonmark`) by removing each individually and seeing if the resulting document roundtrips.
      Brute-force and expensive, but produces nicer output.
      Note that the result may not in fact be minimal.
      """
    ],
    compact_html: [
      type: :boolean,
      default: false,
      doc: "Suppress newlines in pretty-printing"
    ],
    alert_style: [
      type: {:in, [:specific, :semantic]},
      default: :specific,
      doc: "Controls whether alerts render using specific or semantic HTML elements."
    ],
    grid_table_widths: [
      type: :boolean,
      default: false,
      doc: "Render a `<colgroup>` in grid tables with each column's share of the total width."
    ]
  ]

  @syntax_highlight_options_schema [
    engine: [
      type: {:in, [:lumis, :syntect]},
      default: :lumis,
      doc:
        "Syntax highlighting engine. Supported engines are `:lumis` and `:syntect`. See the [Lumis](https://mdex.hexdocs.pm/lumis.html) and [Syntect](https://mdex.hexdocs.pm/syntect.html) guides."
    ],
    opts: [
      type: :keyword_list,
      doc:
        "Engine-specific syntax highlighting options. For `:lumis`, see [`Lumis.options()`](https://hexdocs.pm/lumis/Lumis.html#t:options/0) and the [Lumis guide](https://mdex.hexdocs.pm/lumis.html); defaults to `[formatter: {:html_inline, theme: \"onedark\"}]`. For `:syntect`, `[theme: String.t()]`; see the [Syntect guide](https://mdex.hexdocs.pm/syntect.html)."
    ],
    inline_code: [
      type: :boolean,
      doc:
        "Defaults to `true`. Also highlight inline code that names its language, as in `` `IO.puts(1){:elixir}` `` or `` `IO.puts(1)`{.language-elixir} ``. Lumis only. See the [Lumis guide](https://mdex.hexdocs.pm/lumis.html#inline-code)."
    ],
    formatter: [
      type: :any,
      type_doc: "[`Lumis.formatter()`](https://hexdocs.pm/lumis/Lumis.html#t:formatter/0)",
      doc: false
    ]
  ]

  @schema [
    extension: [
      type: :keyword_list,
      default: [],
      doc:
        "Enable extensions. See comrak's [ExtensionOptions](https://docs.rs/comrak/latest/comrak/struct.ExtensionOptions.html) for more info and examples.",
      keys: @extension_options_schema
    ],
    parse: [
      type: :keyword_list,
      default: [],
      doc:
        "Configure parsing behavior. See comrak's [ParseOptions](https://docs.rs/comrak/latest/comrak/struct.ParseOptions.html) for more info and examples.",
      keys: @parse_options_schema
    ],
    render: [
      type: :keyword_list,
      default: [],
      doc:
        "Configure rendering behavior. See comrak's [RenderOptions](https://docs.rs/comrak/latest/comrak/struct.RenderOptions.html) for more info and examples.",
      keys: @render_options_schema
    ],
    syntax_highlight: [
      type: {:or, [{:keyword_list, @syntax_highlight_options_schema}, nil, {:in, [false]}]},
      default: nil,
      doc: """
      Apply syntax highlighting to code blocks. Defaults to `nil` (disabled).

      The highlighter is compiled into `mdex_native`; pick it with
      `config :mdex_native, syntax_highlighter: :lumis` (or `:syntect`).
      """
    ],
    budget: [
      type:
        {:or,
         [
           {:keyword_list,
            parse_time: [type: {:or, [:non_neg_integer, nil]}],
            parse_memory: [type: {:or, [:non_neg_integer, nil]}]},
           nil
         ]},
      default: nil,
      doc: """
      Limits parsing, using `[parse_time: milliseconds, parse_memory: bytes]`. A parse is cancelled
      once it runs longer than `:parse_time` or holds more than `:parse_memory` bytes of heap.
      Each limit defaults to no limit. A value of `0` or `nil` also means no limit.
      """
    ]
  ]

  # MDEx.Document @default_sanitize_options: the defaults of its
  # @sanitize_options_schema, key for key with `Markup.Sanitize.schema/0`.
  @default_sanitize [
    tags:
      ~w(a abbr acronym area article aside b bdi bdo blockquote br caption center cite code col colgroup data dd del details dfn div dl dt em figcaption figure footer h1 h2 h3 h4 h5 h6 header hgroup hr i img ins kbd li map mark nav ol p pre q rp rt rtc ruby s samp small span strike strong sub summary sup table tbody td th thead time tr tt u ul var wbr),
    add_tags: [],
    rm_tags: [],
    clean_content_tags: ~w(script style),
    add_clean_content_tags: [],
    rm_clean_content_tags: [],
    tag_attributes: %{
      "a" => ~w(href hreflang),
      "bdo" => ~w(dir),
      "blockquote" => ~w(cite),
      "code" => ~w(class style translate tabindex),
      "div" => ~w(class style data-line),
      "col" => ~w(align char charoff span),
      "colgroup" => ~w(align char charoff span),
      "del" => ~w(cite datetime),
      "hr" => ~w(align size width),
      "img" => ~w(align alt height src width),
      "ins" => ~w(cite datetime),
      "ol" => ~w(start),
      "pre" => ~w(class style),
      "q" => ~w(cite),
      "span" => ~w(class style data-line),
      "table" => ~w(align char charoff summary),
      "tbody" => ~w(align char charoff),
      "td" => ~w(align char charoff colspan headers rowspan),
      "tfoot" => ~w(align char charoff),
      "th" => ~w(align char charoff colspan headers rowspan scope),
      "thead" => ~w(align char charoff),
      "tr" => ~w(align char charoff)
    },
    add_tag_attributes: %{},
    rm_tag_attributes: %{},
    tag_attribute_values: %{},
    add_tag_attribute_values: %{},
    rm_tag_attribute_values: %{},
    set_tag_attribute_values: %{},
    set_tag_attribute_value: %{},
    rm_set_tag_attribute_value: %{},
    generic_attribute_prefixes: [],
    add_generic_attribute_prefixes: [],
    rm_generic_attribute_prefixes: [],
    generic_attributes: ~w(lang title),
    add_generic_attributes: [],
    rm_generic_attributes: [],
    url_schemes:
      ~w(bitcoin ftp ftps geo http https im irc ircs magnet mailto mms mx news nntp openpgp4fpr sip sms smsto ssh tel url webcal wtai xmpp),
    add_url_schemes: [],
    rm_url_schemes: [],
    url_relative: :passthrough,
    link_rel: "noopener noreferrer",
    allowed_classes: %{},
    add_allowed_classes: %{},
    rm_allowed_classes: %{},
    strip_comments: true,
    id_prefix: nil
  ]

  def schema, do: @schema
  def default_sanitize, do: @default_sanitize
end
