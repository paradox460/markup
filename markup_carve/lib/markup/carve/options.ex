defmodule Markup.Carve.Options do
  @moduledoc false
  # The language option schemas and the sanitize defaults.

  @parse_options_schema [
    positions: [
      type: :boolean,
      default: false,
      doc: "Record `pos` (lines, columns and UTF-8 byte offsets) on every node."
    ],
    heading_ids: [
      type:
        {:in,
         [:off, :keep_case, :lower, :ascii, :ascii_strict, :ascii_lower, :ascii_strict_lower]},
      default: :keep_case,
      doc:
        "How generated heading ids are spelled: `:off` generates none; `:lower` lowercases; the `:ascii*` modes transliterate to ASCII (`:ascii_strict` drops what can't be transliterated)."
    ]
  ]

  @render_options_schema [
    sections: [
      type: :boolean,
      default: true,
      doc: "Wrap headings and their content in `<section>`."
    ],
    source_lines: [
      type: :boolean,
      default: false,
      doc: "Add `data-source-line` to blocks."
    ],
    mode: [
      type: {:in, [:interactive, :static]},
      default: :interactive,
      doc: "HTML render mode; `:static` flattens interactive constructs."
    ],
    raw_html: [
      type: :boolean,
      default: false,
      doc:
        "Emit raw HTML written in the source (`` `x`{=html} ``, ```` ```=html ````). Off by default, as in carve-rs, which then renders it as code. `Markup.Carve.Raw` nodes from plugins aren't affected."
    ],
    profile: [
      type: {:in, [:full, :article, :comment, :minimal]},
      default: :full,
      doc:
        "carve-rs feature-restriction profile for untrusted input. Any profile other than `:full` rejects `Markup.Carve.Raw` nodes unless `allow_raw: true`."
    ],
    allow_raw: [
      type: :boolean,
      default: false,
      doc:
        "Render `Markup.Carve.Raw` nodes from plugins under a restricting `profile:`. `Markup.Carve.Raw` is written verbatim and bypasses the profile, so without this such a document fails with reason `:raw_not_allowed`. Enable only if every plugin that emits `Markup.Carve.Raw` is trusted."
    ],
    mention_url: [
      type: {:or, [:string, nil]},
      default: nil,
      doc:
        "URL template for `@user` mentions; `{name}` is replaced, e.g. `\"https://example.com/{name}\"`."
    ],
    tag_url: [
      type: {:or, [:string, nil]},
      default: nil,
      doc: "URL template for `#tag`s; `{name}` is replaced."
    ],
    symbols: [
      type: {:map, :string, :string},
      default: %{},
      doc:
        "`:name:` replacements, emitted as _trusted_ raw HTML. Never build them from user input."
    ],
    smart_typography: [
      type: :boolean,
      default: true,
      doc: "Write smart punctuation as glyphs; `false` keeps the characters as typed."
    ],
    soft_break: [
      type: {:in, [:newline, :space, :br]},
      default: :newline,
      doc: "How a soft line break is written in HTML."
    ],
    heading_shift: [
      type: {:in, 0..5},
      default: 0,
      doc: "Add this to every heading's level when rendering."
    ],
    align_tables: [
      type: :boolean,
      default: false,
      doc: "`:carve` output only: align table columns."
    ]
  ]

  @syntax_highlight_options_schema [
    engine: [type: {:in, [:lumis, :syntect]}, required: true, doc: "Highlighter to use."],
    opts: [type: :keyword_list, default: [], doc: "Engine-specific options."]
  ]

  # MDEx's sanitize defaults (MIT), extended so the markup carve-rs 0.2 generates
  # survives sanitizing: sections, footnotes, task lists, alignment, figures,
  # admonitions, and the `#id` and `.class` of block attribute lines. The test
  # "sanitizing keeps carve's own markup" checks this against carve's own output.
  # The schema is `Markup.Sanitize.schema/0`.
  @default_sanitize_options NimbleOptions.validate!(
                              [
                                tags:
                                  ~w(a abbr acronym area article aside b bdi bdo blockquote br caption center cite code col colgroup data dd del details dfn div dl dt em figcaption figure footer h1 h2 h3 h4 h5 h6 header hgroup hr i img input ins kbd li map mark nav ol p pre q rp rt rtc ruby s samp section small span strike strong sub summary sup table tbody td tfoot th thead time tr tt u ul var wbr),
                                clean_content_tags: ~w(script style),
                                tag_attributes: %{
                                  "a" => ~w(href hreflang id class role aria-label),
                                  "aside" => ~w(id class role aria-label aria-labelledby),
                                  "bdo" => ~w(dir),
                                  "blockquote" => ~w(id class cite),
                                  "code" => ~w(class style translate tabindex),
                                  "div" => ~w(id class style role aria-label data-line),
                                  "col" => ~w(align char charoff span style),
                                  "colgroup" => ~w(align char charoff span),
                                  "del" => ~w(id class cite datetime),
                                  "em" => ~w(id class),
                                  "figure" => ~w(id class),
                                  "h1" => ~w(id class),
                                  "h2" => ~w(id class),
                                  "h3" => ~w(id class),
                                  "h4" => ~w(id class),
                                  "h5" => ~w(id class),
                                  "h6" => ~w(id class),
                                  "hr" => ~w(align size width),
                                  "img" => ~w(id class align alt height src width),
                                  "input" => ~w(disabled type checked aria-label),
                                  "ins" => ~w(id class cite datetime),
                                  "li" => ~w(id class style data-task-state),
                                  "mark" => ~w(id class),
                                  "ol" => ~w(id class start type data-delim),
                                  "p" => ~w(id class),
                                  "pre" => ~w(id class style),
                                  "q" => ~w(cite),
                                  "section" => ~w(id class role aria-label aria-labelledby),
                                  "span" => ~w(id class style role data-line),
                                  "strong" => ~w(id class),
                                  "table" => ~w(id class align char charoff summary),
                                  "tbody" => ~w(align char charoff),
                                  "td" =>
                                    ~w(class align char charoff colspan headers rowspan style),
                                  "tfoot" => ~w(align char charoff),
                                  "th" =>
                                    ~w(class align char charoff colspan headers rowspan scope style),
                                  "thead" => ~w(align char charoff),
                                  "time" => ~w(id class datetime),
                                  "tr" => ~w(class align char charoff),
                                  "ul" => ~w(id class)
                                },
                                generic_attributes: ~w(lang title),
                                url_schemes:
                                  ~w(bitcoin ftp ftps geo http https im irc ircs magnet mailto mms mx news nntp openpgp4fpr sip sms smsto ssh tel url webcal wtai xmpp),
                                url_relative: :passthrough,
                                link_rel: "noopener noreferrer",
                                strip_comments: true,
                                id_prefix: nil
                              ],
                              Markup.Sanitize.schema()
                            )

  if Enum.sort(Keyword.keys(@default_sanitize_options)) !=
       Enum.sort(Keyword.keys(Markup.Sanitize.schema())) do
    raise "carve sanitize defaults do not cover Markup.Sanitize.schema/0"
  end

  @schema [
    extensions: [
      type: {:list, :any},
      default: [],
      doc: """
      carve-rs standard extensions, in registration order: a name or
      `{name, options}`, e.g. `[:table_of_contents, heading_permalinks: [symbol: "§"]]`.
      Names are `Markup.Carve.extensions/0`. Options (omitted keys keep the engine
      default): `autolink` (`allowed_schemes`), `citations` (`mode`:
      `:numbered | :author_date`), `code_group` (`mode`: `:css | :aria`,
      `wrapper_class`, `panel_class`, `label_class`, `radio_class`, `id_prefix`,
      `group_label`), `color_swatch` (`position`: `:before | :after | :none`,
      `shape`: `:square | :round | :ring`, `tint`, `reveal`), `external_links`
      (`target`, `rel`, `nofollow`), `fenced_render` (`languages`, `css_class`,
      `tag`: `:pre | :div`, `content_mode`: `:text | :json`, `wrap_in_figure`,
      `figure_class`, `label`), the `fenced_render_*` presets (`css_class`, `tag`,
      `wrap_in_figure`, `figure_class`, `label`), `heading_numbers` (`min_level`,
      `label`, `crossref`: `:number | :number_title | :title`), `heading_permalinks`
      (`symbol`, `css_class`, `aria_label`, `levels`, `prepend`, `show_on_hover`,
      `copy_to_clipboard`, `lowercase_ids`), `heading_reference` (`css_class`),
      `index` (`backref_label`), `link_policy` (`allowed_schemes`, `denied_schemes`,
      `allowed_domains`, `denied_domains`, `allow_external`, `allow_internal`,
      `rel`, `base_host`), `math_block` (`language`), `smart_quotes` (`locale`,
      `open_double_quote`, `close_double_quote`, `open_single_quote`,
      `close_single_quote`), `tab_normalize` (`width`), `table_of_contents`
      (`min_level`, `max_level`, `list_type`: `:ul | :ol`, `css_class`, `position`:
      `:top | :bottom`, `collapsible`, `summary`, `open`), `tabs` (`mode`:
      `:css | :aria`), `wikilinks` (`css_class`, `new_window`). Putting the option
      again merges by name: a repeated name replaces its entry in place.
      """
    ],
    parse: [
      type: :keyword_list,
      keys: @parse_options_schema,
      default: NimbleOptions.validate!([], @parse_options_schema),
      doc: "carve-rs parser options."
    ],
    render: [
      type: :keyword_list,
      keys: @render_options_schema,
      default: NimbleOptions.validate!([], @render_options_schema),
      doc: "carve-rs renderer options."
    ],
    syntax_highlight: [
      type: {:or, [nil, {:keyword_list, @syntax_highlight_options_schema}]},
      default: nil,
      doc:
        "Code block highlighting, e.g. `[engine: :syntect]` or `[engine: :lumis]`. `nil` disables it."
    ]
  ]

  @doc false
  def schema, do: @schema

  @doc false
  def default_sanitize_options, do: @default_sanitize_options
end
