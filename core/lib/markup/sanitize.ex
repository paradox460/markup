defmodule Markup.Sanitize do
  @moduledoc """
  The ammonia sanitize option schema every language shares, plus the helpers
  that escape braces for HEEx.

  Pass `sanitize:` to any render function and the final HTML gets sanitized.
  Your options are merged over the language's `default_sanitize_options/0`, and
  `nil` turns sanitizing off. The option names follow
  [ammonia's `Builder`](https://docs.rs/ammonia/latest/ammonia/struct.Builder.html);
  see `schema/0`.
  """

  # Copied from MDEx.Document @sanitize_options_schema (MIT,
  # https://github.com/leandrocp/mdex). Each language's
  # `default_sanitize_options/0` owns the non-empty defaults.
  @schema [
    tags: [type: {:list, :string}, doc: "Sets the tags that are allowed."],
    add_tags: [
      type: {:list, :string},
      default: [],
      doc: "Adds tags to the allowlist without replacing the existing ones."
    ],
    rm_tags: [type: {:list, :string}, default: [], doc: "Removes tags from the allowlist."],
    clean_content_tags: [
      type: {:list, :string},
      doc: "Sets the tags whose contents are removed from the output entirely."
    ],
    add_clean_content_tags: [
      type: {:list, :string},
      default: [],
      doc: "Adds clean-content tags to the blocklist without replacing the existing ones."
    ],
    rm_clean_content_tags: [
      type: {:list, :string},
      default: [],
      doc: "Removes clean-content tags from the blocklist."
    ],
    tag_attributes: [
      type: {:map, :string, {:list, :string}},
      doc: "Sets the HTML attributes that are allowed on specific tags."
    ],
    add_tag_attributes: [
      type: {:map, :string, {:list, :string}},
      default: %{},
      doc: "Adds allowed tag-specific attributes without replacing the existing ones."
    ],
    rm_tag_attributes: [
      type: {:map, :string, {:list, :string}},
      default: %{},
      doc: "Removes allowed tag-specific attributes."
    ],
    tag_attribute_values: [
      type: {:map, :string, {:map, :string, {:list, :string}}},
      default: %{},
      doc: "Sets the values of HTML attributes that are allowed on specific tags."
    ],
    add_tag_attribute_values: [
      type: {:map, :string, {:map, :string, {:list, :string}}},
      default: %{},
      doc:
        "Adds allowed tag-specific attribute values without replacing the existing ones."
    ],
    rm_tag_attribute_values: [
      type: {:map, :string, {:map, :string, {:list, :string}}},
      default: %{},
      doc: "Removes allowed tag-specific attribute values."
    ],
    set_tag_attribute_values: [
      type: {:map, :string, {:map, :string, :string}},
      default: %{},
      doc: "Sets the values of HTML attributes to set on specific tags."
    ],
    set_tag_attribute_value: [
      type: {:map, :string, {:map, :string, :string}},
      default: %{},
      doc: "Adds an attribute value to set on a specific element."
    ],
    rm_set_tag_attribute_value: [
      type: {:map, :string, :string},
      default: %{},
      doc: "Removes tag-specific attribute values that would otherwise be set."
    ],
    generic_attribute_prefixes: [
      type: {:list, :string},
      default: [],
      doc: "Sets the prefix of attributes that are allowed on any tag."
    ],
    add_generic_attribute_prefixes: [
      type: {:list, :string},
      default: [],
      doc: "Adds allowed attribute prefixes without replacing the existing ones."
    ],
    rm_generic_attribute_prefixes: [
      type: {:list, :string},
      default: [],
      doc: "Removes allowed attribute prefixes."
    ],
    generic_attributes: [
      type: {:list, :string},
      doc: "Sets the attributes that are allowed on any tag."
    ],
    add_generic_attributes: [
      type: {:list, :string},
      default: [],
      doc: "Adds attributes allowed on any tag without replacing the existing ones."
    ],
    rm_generic_attributes: [
      type: {:list, :string},
      default: [],
      doc: "Removes attributes allowed on any tag."
    ],
    url_schemes: [
      type: {:list, :string},
      doc: "Sets the URL schemes allowed in `href` and `src` attributes."
    ],
    add_url_schemes: [
      type: {:list, :string},
      default: [],
      doc: "Adds allowed URL schemes without replacing the existing ones."
    ],
    rm_url_schemes: [
      type: {:list, :string},
      default: [],
      doc: "Removes allowed URL schemes."
    ],
    url_relative: [
      type:
        {:or,
         [
           {:in, [:deny, :passthrough]},
           {:tuple, [:atom, :string]},
           {:tuple, [:atom, {:tuple, [:string, :string]}]}
         ]},
      doc:
        "How relative URLs are handled: `:passthrough`, `:deny`, `{:rewrite_with_base, base}`, or `{:rewrite_with_root, {root, path}}`."
    ],
    link_rel: [
      type: {:or, [:string, nil]},
      doc:
        "A `rel` attribute to add to links. It must be `nil` when `rel` is an allowed attribute."
    ],
    allowed_classes: [
      type: {:map, :string, {:list, :string}},
      default: %{},
      doc: "Sets the CSS classes allowed on specific tags."
    ],
    add_allowed_classes: [
      type: {:map, :string, {:list, :string}},
      default: %{},
      doc: "Adds allowed classes without replacing the existing ones."
    ],
    rm_allowed_classes: [
      type: {:map, :string, {:list, :string}},
      default: %{},
      doc: "Removes allowed classes."
    ],
    strip_comments: [type: :boolean, doc: "Whether HTML comments are stripped."],
    id_prefix: [
      type: {:or, [:string, nil]},
      doc:
        "Prefixes every `id` attribute value with the given string. The tag and attribute still have to be allowed."
    ]
  ]

  @doc "The sanitize option schema. The languages supply the defaults."
  @spec schema() :: keyword()
  def schema, do: @schema

  @doc false
  # Merges `value` over `current` over the language defaults, then validates.
  @spec merge(module(), keyword() | nil, keyword()) :: keyword()
  def merge(language, current, value) do
    language.default_sanitize_options()
    |> Keyword.merge(current || [])
    |> Keyword.merge(value)
    |> NimbleOptions.validate!(@schema)
  end

  @doc """
  Resolves option combinations that ammonia rejects. A tag listed in
  `allowed_classes`/`add_allowed_classes` loses `class` from its
  `tag_attributes`/`add_tag_attributes`, so the class allowlist alone decides
  which classes it keeps. Languages call this on
  `Markup.Document.get_option(doc, :sanitize)` before they sanitize.
  """
  @spec prepare(keyword() | nil) :: keyword() | nil
  def prepare(nil), do: nil

  # Adapted from MDEx.Document (MIT)
  def prepare(kw) do
    case Map.keys(kw[:allowed_classes] || %{}) ++ Map.keys(kw[:add_allowed_classes] || %{}) do
      [] ->
        kw

      tags ->
        Enum.reduce([:tag_attributes, :add_tag_attributes], kw, fn key, kw ->
          Keyword.update(kw, key, nil, fn
            nil ->
              nil

            attributes ->
              Map.new(attributes, fn {tag, attrs} ->
                if tag in tags,
                  do: {tag, Enum.reject(attrs, &(&1 == "class"))},
                  else: {tag, attrs}
              end)
          end)
        end)
    end
  end

  @doc false
  # Turns braces into entities so HEEx reads them as text, not expressions.
  @spec escape_braces(String.t()) :: String.t()
  def escape_braces(html),
    do: html |> String.replace("{", "&lbrace;") |> String.replace("}", "&rbrace;")

  @doc false
  # Turns braces into entities everywhere except inside <script>/<style>. HEEx
  # doesn't interpolate those, and escaping would break their JS/CSS.
  @spec escape_html_braces(String.t()) :: String.t()
  def escape_html_braces(html) do
    ~r/<(script|style)\b[^>]*>.*?<\/\1\s*>/is
    |> Regex.split(html, include_captures: true)
    |> Enum.with_index()
    |> Enum.map_join(fn
      {part, i} when rem(i, 2) == 0 -> escape_braces(part)
      {part, _} -> part
    end)
  end
end
