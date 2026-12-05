defmodule Markup.Carve.Extensions do
  @moduledoc false
  # carve-rs standard extensions by name (snake_case), with NimbleOptions
  # schemas for the ones that take options. No defaults: an omitted option keeps
  # the engine's default.

  @schemas %{
    autolink: [allowed_schemes: [type: {:list, :string}]],
    citations: [mode: [type: {:in, [:numbered, :author_date]}]],
    code_callouts: [],
    code_group: [
      mode: [type: {:in, [:css, :aria]}],
      wrapper_class: [type: :string],
      panel_class: [type: :string],
      label_class: [type: :string],
      radio_class: [type: :string],
      id_prefix: [type: :string],
      group_label: [type: :string]
    ],
    color_swatch: [
      position: [type: {:in, [:before, :after, :none]}],
      shape: [type: {:in, [:square, :round, :ring]}],
      tint: [type: :boolean],
      reveal: [type: :boolean]
    ],
    details: [],
    external_links: [target: [type: :string], rel: [type: :string], nofollow: [type: :boolean]],
    fenced_render: [
      languages: [type: {:list, :string}, required: true],
      css_class: [type: :string],
      tag: [type: {:in, [:pre, :div]}],
      content_mode: [type: {:in, [:text, :json]}],
      wrap_in_figure: [type: :boolean],
      figure_class: [type: :string],
      label: [type: :string]
    ],
    glossary: [],
    heading_numbers: [
      min_level: [type: {:in, 1..6}],
      label: [type: :string],
      crossref: [type: {:in, [:number, :number_title, :title]}]
    ],
    heading_permalinks: [
      symbol: [type: :string],
      css_class: [type: :string],
      aria_label: [type: :string],
      levels: [type: {:list, {:in, 1..6}}],
      prepend: [type: :boolean],
      show_on_hover: [type: :boolean],
      copy_to_clipboard: [type: :boolean],
      lowercase_ids: [type: :boolean]
    ],
    heading_reference: [css_class: [type: :string]],
    img_fence: [],
    index: [backref_label: [type: :string]],
    inline_footnotes_to_parentheses: [],
    link_policy: [
      allowed_schemes: [type: {:list, :string}],
      denied_schemes: [type: {:list, :string}],
      allowed_domains: [type: {:list, :string}],
      denied_domains: [type: {:list, :string}],
      allow_external: [type: :boolean],
      allow_internal: [type: :boolean],
      rel: [type: {:list, :string}],
      base_host: [type: :string]
    ],
    list_table: [],
    math_block: [language: [type: :string]],
    semantic_span: [],
    smart_quotes: [
      locale: [type: :string],
      open_double_quote: [type: :string],
      close_double_quote: [type: :string],
      open_single_quote: [type: :string],
      close_single_quote: [type: :string]
    ],
    spoiler: [],
    tab_normalize: [width: [type: :pos_integer]],
    table_of_contents: [
      min_level: [type: {:in, 1..6}],
      max_level: [type: {:in, 1..6}],
      list_type: [type: {:in, [:ul, :ol]}],
      css_class: [type: :string],
      position: [type: {:in, [:top, :bottom]}],
      collapsible: [type: :boolean],
      summary: [type: :string],
      open: [type: :boolean]
    ],
    tabs: [mode: [type: {:in, [:css, :aria]}]],
    toc_placement: [],
    wikilinks: [css_class: [type: :string], new_window: [type: :boolean]]
  }

  @preset_schema [
    css_class: [type: :string],
    tag: [type: {:in, [:pre, :div]}],
    wrap_in_figure: [type: :boolean],
    figure_class: [type: :string],
    label: [type: :string]
  ]

  @preset_languages %{
    fenced_render_abc: ["abc"],
    fenced_render_chart: ["chart"],
    fenced_render_d2: ["d2"],
    fenced_render_graphviz: ["dot", "graphviz"],
    fenced_render_mermaid: ["mermaid"],
    fenced_render_plantuml: ["plantuml", "puml"],
    fenced_render_vega_lite: ["vega-lite"],
    fenced_render_wavedrom: ["wavedrom"]
  }

  @schemas Map.merge(
             @schemas,
             Map.new(@preset_languages, fn {name, _} -> {name, @preset_schema} end)
           )

  @names @schemas |> Map.keys() |> Enum.sort()

  @type t :: [{atom(), keyword()}]

  @doc false
  @spec names() :: [atom()]
  def names, do: @names

  @doc false
  # Normalizes `name | {name, opts}` entries; for a repeated name the last
  # options win, at the first one's position.
  @spec validate!(list()) :: t()
  def validate!(list) when is_list(list) do
    list
    |> Enum.map(&entry!/1)
    |> Enum.reduce([], fn {n, o}, acc -> put(acc, n, o) end)
  end

  @doc false
  # Merges `new` into `current` by name: an existing name is replaced in place,
  # new names append.
  @spec merge(t(), t()) :: t()
  def merge(current, new), do: Enum.reduce(new, current, fn {n, o}, acc -> put(acc, n, o) end)

  defp put(acc, name, opts) do
    if List.keymember?(acc, name, 0),
      do: List.keyreplace(acc, name, 0, {name, opts}),
      else: acc ++ [{name, opts}]
  end

  defp entry!({name, opts}) when is_atom(name) and is_list(opts) do
    name!(name)
    {name, NimbleOptions.validate!(opts, Map.fetch!(@schemas, name))}
  end

  defp entry!(name) when is_atom(name), do: entry!({name, []})

  defp entry!(other), do: raise(ArgumentError, "invalid carve extension entry: #{inspect(other)}")

  defp name!(name) when is_map_key(@schemas, name), do: :ok

  defp name!(name) do
    raise ArgumentError,
          "unknown carve extension #{inspect(name)}; expected one of #{inspect(@names)}"
  end

  @doc false
  # The NIF's spelling: option keys as strings, atom values kebab-cased.
  @spec to_native(t()) :: [{String.t(), [{String.t(), term()}]}]
  def to_native(list) do
    for {name, opts} <- list do
      {Atom.to_string(name), for({k, v} <- opts, do: {Atom.to_string(k), value(v)})}
    end
  end

  defp value(value) when is_boolean(value), do: value
  defp value(value) when is_atom(value), do: kebab(value)
  defp value(value), do: value

  defp kebab(atom), do: atom |> Atom.to_string() |> String.replace("_", "-")

  @doc false
  # Code block languages that enabled extensions render themselves, so syntax
  # highlighting must leave them alone.
  @spec claimed_languages(t()) :: [String.t()]
  def claimed_languages(list) do
    Enum.flat_map(list, fn
      {:fenced_render, opts} -> Keyword.get(opts, :languages, [])
      {:math_block, opts} -> [Keyword.get(opts, :language, "math")]
      {:img_fence, _} -> ["img", "image"]
      {name, _} -> Map.get(@preset_languages, name, [])
    end)
  end
end
