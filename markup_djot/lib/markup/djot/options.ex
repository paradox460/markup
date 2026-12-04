defmodule Markup.Djot.Options do
  @moduledoc false
  # Djot's own option schema and sanitize defaults.

  @render_options_schema [
    renderer: [
      type: {:in, [:default, :minified, :indented]},
      default: :default,
      doc: "Which jotdown HTML renderer to use."
    ],
    indent_string: [
      type: :string,
      default: "\t",
      doc: "Indentation per level for the `:indented` renderer."
    ],
    indent_initial_level: [
      type: :non_neg_integer,
      default: 0,
      doc: "Starting indentation level for the `:indented` renderer."
    ]
  ]

  @syntax_highlight_options_schema [
    engine: [type: {:in, [:lumis, :syntect]}, required: true, doc: "Highlighter to use."],
    opts: [type: :keyword_list, default: [], doc: "Engine-specific options."]
  ]

  @schema [
    render: [
      type: :keyword_list,
      keys: @render_options_schema,
      default: [],
      doc: "jotdown renderer options."
    ],
    syntax_highlight: [
      type: {:or, [nil, {:keyword_list, @syntax_highlight_options_schema}]},
      default: nil,
      doc:
        "Code block highlighting, e.g. `[engine: :syntect]` or `[engine: :lumis]`. `nil` disables it."
    ]
  ]

  # MDEx's sanitize defaults (MIT), extended so djot's own output (sections,
  # footnotes, task lists, alignment) survives sanitizing.
  @default_sanitize_options NimbleOptions.validate!(
                              [
                                tags:
                                  ~w(a abbr acronym area article aside b bdi bdo blockquote br caption center cite code col colgroup data dd del details dfn div dl dt em figcaption figure footer h1 h2 h3 h4 h5 h6 header hgroup hr i img input ins kbd li map mark nav ol p pre q rp rt rtc ruby s samp section small span strike strong sub summary sup table tbody td th thead time tr tt u ul var wbr),
                                clean_content_tags: ~w(script style),
                                tag_attributes: %{
                                  "a" => ~w(href hreflang id role),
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
                                  "input" => ~w(disabled type checked),
                                  "ins" => ~w(cite datetime),
                                  "li" => ~w(id class),
                                  "ol" => ~w(start type),
                                  "pre" => ~w(class style),
                                  "q" => ~w(cite),
                                  "section" => ~w(id role),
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

  def schema, do: @schema
  def default_sanitize_options, do: @default_sanitize_options
end
