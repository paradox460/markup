defmodule Markup.Carve.Options do
  @moduledoc false
  # The language option schemas and the sanitize defaults.

  @parse_options_schema [
    positions: [
      type: :boolean,
      default: false,
      doc: "Record `pos` (codepoint spans) on every node."
    ],
    lowercase_heading_ids: [
      type: :boolean,
      default: false,
      doc: "Lowercase generated heading ids."
    ],
    ascii_heading_ids: [
      type: {:in, [:off, :fold, :strict]},
      default: :off,
      doc: "Transliterate generated heading ids to ASCII."
    ]
  ]

  @render_options_schema [
    sections: [
      type: :boolean,
      default: true,
      doc: "Wrap top-level headings and their content in `<section>`."
    ],
    source_lines: [
      type: :boolean,
      default: false,
      doc: "Add `data-source-line` to top-level blocks."
    ],
    mode: [
      type: {:in, [:interactive, :static]},
      default: :interactive,
      doc: "HTML render mode; `:static` flattens interactive constructs."
    ],
    safe: [
      type: :boolean,
      default: false,
      doc:
        "Escape raw HTML (`` `x`{=html} ``, ```` ```=html ````) instead of emitting it. `Markup.Carve.Raw` nodes are rejected unless `allow_raw: true`."
    ],
    profile: [
      type: {:in, [nil, :full, :article, :comment, :minimal]},
      default: nil,
      doc:
        "carve-rs feature-restriction profile for untrusted input. `Markup.Carve.Raw` nodes are rejected unless `allow_raw: true`."
    ],
    profile_base_host: [
      type: {:or, [:string, nil]},
      default: nil,
      doc: "Host the profile's link policy treats as internal."
    ],
    allow_raw: [
      type: :boolean,
      default: false,
      doc:
        "Render `Markup.Carve.Raw` nodes from plugins when `safe:` or `profile:` is set. `Markup.Carve.Raw` is written verbatim, bypassing both, so without this such a document fails with reason `:raw_not_allowed`. Enable only if every plugin that emits `Markup.Carve.Raw` is trusted."
    ],
    mention_url: [
      type: {:or, [:string, nil]},
      default: nil,
      doc: "URL template for `@user` mentions, e.g. `\"https://example.com/{}\"`."
    ],
    tag_url: [
      type: {:or, [:string, nil]},
      default: nil,
      doc: "URL template for `#tag`s."
    ],
    symbols: [
      type: {:map, :string, :string},
      default: %{},
      doc:
        "`:name:` replacements, emitted as _trusted_ raw HTML. Never build them from user input."
    ],
    smart_typography: [
      type: {:in, [:glyph, :source, :quotes_source]},
      default: :glyph,
      doc: "Markdown output only: emit glyphs or the author's source runs."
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

  # MDEx's sanitize defaults (MIT), extended so carve's own output (sections,
  # footnotes, task lists, alignment) survives sanitizing. The schema is
  # `Markup.Sanitize.schema/0`.
  @default_sanitize_options NimbleOptions.validate!(
                              [
                                tags:
                                  ~w(a abbr acronym area article aside b bdi bdo blockquote br caption center cite code col colgroup data dd del details dfn div dl dt em figcaption figure footer h1 h2 h3 h4 h5 h6 header hgroup hr i img input ins kbd li map mark nav ol p pre q rp rt rtc ruby s samp section small span strike strong sub summary sup table tbody td th thead time tr tt u ul var wbr),
                                clean_content_tags: ~w(script style),
                                tag_attributes: %{
                                  "a" => ~w(href hreflang id role aria-label),
                                  "bdo" => ~w(dir),
                                  "blockquote" => ~w(cite),
                                  "code" => ~w(class style translate tabindex),
                                  "div" => ~w(class style data-line),
                                  "col" => ~w(align char charoff span),
                                  "colgroup" => ~w(align char charoff span),
                                  "del" => ~w(cite datetime),
                                  "h1" => ~w(id),
                                  "h2" => ~w(id),
                                  "h3" => ~w(id),
                                  "h4" => ~w(id),
                                  "h5" => ~w(id),
                                  "h6" => ~w(id),
                                  "hr" => ~w(align size width),
                                  "img" => ~w(align alt height src width),
                                  "input" => ~w(disabled type checked aria-label),
                                  "ins" => ~w(cite datetime),
                                  "li" => ~w(id class data-task-state),
                                  "ol" => ~w(start type),
                                  "pre" => ~w(class style),
                                  "q" => ~w(cite),
                                  "section" => ~w(id role aria-label),
                                  "span" => ~w(class style data-line),
                                  "table" => ~w(align char charoff summary),
                                  "tbody" => ~w(align char charoff),
                                  "td" => ~w(align char charoff colspan headers rowspan style),
                                  "tfoot" => ~w(align char charoff),
                                  "th" =>
                                    ~w(align char charoff colspan headers rowspan scope style),
                                  "thead" => ~w(align char charoff),
                                  "tr" => ~w(align char charoff),
                                  "ul" => ~w(class)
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
      carve-rs built-in extensions, in render order: a name or `{name, options}`,
      e.g. `[:table_of_contents, heading_permalinks: [symbol: "§"]]`. Names are
      `Markup.Carve.extensions/0`. Options (omitted keys keep the engine default):
      `autolink` (`allowed_schemes`), `code_group` (`wrapper_class`, `panel_class`,
      `label_class`, `radio_class`, `id_prefix`), `external_links` (`target`, `rel`,
      `nofollow`), `heading_level_shift` (`shift`), `heading_permalinks` (`symbol`,
      `css_class`, `aria_label`, `levels`, `prepend`, `show_on_hover`,
      `copy_to_clipboard`, `lowercase_ids`), `heading_reference` (`css_class`),
      `math_block` (`language`), `wikilinks` (`css_class`, `new_window`),
      `heading_numbers` (`min_level`, `label`, `crossref`: `:number | :number_title | :title`),
      `table_of_contents` (`min_level`, `max_level`, `list_type`: `:ul | :ol`,
      `css_class`, `position`: `:top | :bottom`, `lowercase_ids`), `tabs` (`mode`:
      `:css | :aria`, `wrapper_class`, `tab_class`, `label_class`, `radio_class`,
      `id_prefix`), `fenced_render` (`languages`, `css_class`, `tag`, `content_mode`:
      `:text | :json`, `wrap_in_figure`, `figure_class`), `img_fence` (`allow_style`,
      `allow_links`, `allow_animation`, `allow_external_images`). Putting the option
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
