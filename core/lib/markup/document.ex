defmodule Markup.Document do
  @moduledoc """
  A markup document: a tree of language nodes plus a Req-like pipeline of
  options and steps.

  The API mirrors `MDEx.Document`, so porting a plugin is mostly mechanical.
  Each document belongs to one `Markup.Language` (`language`), and its node
  structs live under that language's namespace (`Markup.Djot.Strong`,
  `Markup.Markdown.Strong`, …).

  ## Tree

  `nodes` holds the top-level blocks. Documents and nodes implement `Access`
  and `Enumerable` (a pre-order walk, the root included):

      doc = Markup.parse_document!("Hello *world*", language: :djot)
      doc[:strong]
      #=> [%Markup.Djot.Strong{nodes: [%Markup.Djot.Text{literal: "world"}]}]

  A selector can be a node module, a bare atom, a struct pattern whose
  non-default fields must match (`%Markup.Djot.Heading{level: 2}`), a 1-arity
  predicate, or an integer index into the pre-order walk. A bare atom that's
  one of `Markup.Node.kinds/0` matches every node of that kind, whatever the
  language calls it (`:emphasis` finds `Markup.Markdown.Emph`). Any other atom
  resolves under the language's node namespace (`:div` → `Markup.Djot.Div`).

  ## Pipeline

  A plugin is a module with an `attach/2` function (or just a 1-arity function)
  that registers options, puts options and appends steps. A step is a 1-arity
  function or `{module, function, args}`. It gets the document and returns it,
  or returns `halt/2`'s `{document, exception}`.

      defmodule ShoutPlugin do
        alias Markup.Document

        def attach(doc, opts) do
          doc
          |> Document.register_options([:shout])
          |> Document.put_options(opts)
          |> Document.append_steps(shout: &shout/1)
        end

        defp shout(doc) do
          if Document.get_option(doc, :shout) do
            Document.update_nodes(doc, :text, &%{&1 | literal: String.upcase(&1.literal)})
          else
            doc
          end
        end
      end

  ### Private keys set by Markup

  Steps can read these with `get_private/3`:

    * `:heex` - `true` while rendering for `Markup.to_heex/2` or `~MU"..."HEEX`.
      Raw HTML nodes are written out verbatim, so braces in element content would
      be read as HEEx expressions. Build that HTML with `Markup.safe_html(html, heex: true)`.
    * `:stream` - `%{id: id}` on each per-block document built by `Markup.stream/2`.
      Plugins that inject page-level content (scripts, styles) should skip these
      documents, and should put the id in element ids so they stay unique across blocks.

  ## Options

  Every language takes `:plugins`, `:sanitize` (see `Markup.Sanitize`) and
  `:assigns`, plus its own keys (`c:Markup.Language.options_schema/0`).
  """

  use Markup.Document.Access

  alias Markup.Document.Access, as: DocAccess
  alias Markup.Document.Traversal
  alias Markup.Languages

  @core_options [:plugins, :sanitize, :assigns]

  defstruct language: nil,
            nodes: [],
            source: nil,
            options: [],
            registered_options: MapSet.new(@core_options),
            steps: [],
            current_steps: [],
            halted: false,
            private: %{}

  @type step :: (t() -> t() | {t(), Exception.t()}) | {module(), atom(), [term()]}
  @type plugin :: module() | {module(), keyword()} | (t() -> t())
  @type selector :: module() | atom() | struct() | (struct() -> boolean()) | integer()

  @type t :: %__MODULE__{
          language: module() | nil,
          nodes: [struct()],
          source: String.t() | nil,
          options: keyword(),
          registered_options: MapSet.t(atom()),
          steps: keyword(step()),
          current_steps: [atom()],
          halted: boolean(),
          private: map()
        }

  @doc false
  # Builds an empty document for `language`; see `Markup.new/1`.
  @spec new(module(), keyword()) :: t()
  def new(language, opts \\ []) when is_atom(language) do
    %__MODULE__{} |> put_language(language) |> put_options(opts)
  end

  @doc false
  # Binds a language-less document to `language`, filling the language's
  # option defaults under any options already set.
  @spec put_language(t(), module()) :: t()
  def put_language(%__MODULE__{language: nil} = doc, language) do
    schema = language.options_schema()
    builtin = schema |> Keyword.keys() |> MapSet.new()

    defaults =
      NimbleOptions.validate!([], schema) ++ [sanitize: nil, assigns: %{}]

    %{
      doc
      | language: language,
        options: Keyword.merge(defaults, doc.options),
        registered_options: MapSet.union(doc.registered_options, builtin),
        private: Map.put(doc.private, :language_builtin, builtin)
    }
  end

  def put_language(%__MODULE__{language: language} = doc, language), do: doc

  def put_language(%__MODULE__{language: current}, language),
    do: raise(ArgumentError, "document is #{current.id()}, not #{language.id()}")

  @doc "Registers user option keys so `put_options/2` accepts them."
  @spec register_options(t(), [atom()]) :: t()
  def register_options(%__MODULE__{} = doc, options) when is_list(options) do
    %{doc | registered_options: MapSet.union(doc.registered_options, MapSet.new(options))}
  end

  @doc """
  Merges options into the document. `:plugins` get attached first, then the
  rest of the keys are applied in order.

  Language keys are merged with `c:Markup.Language.merge_option/3` (a deep
  keyword merge by default) and then validated. `:sanitize` is merged over the
  language's default sanitize options, and `nil` turns it off. `:assigns` are
  map-merged.

  Raises `ArgumentError` for any key that's neither built in nor registered.
  """
  @spec put_options(t(), keyword()) :: t()
  def put_options(%__MODULE__{} = doc, options) when is_list(options) do
    {plugins, rest} = Keyword.pop_values(options, :plugins)
    doc = Enum.reduce(plugins, doc, &put_plugins(&2, &1))
    Enum.reduce(rest, doc, fn {key, value}, acc -> put_option(acc, key, value) end)
  end

  defp put_option(%{language: language} = doc, :language, value) do
    if value == language or (language && value == language.id()) do
      doc
    else
      raise ArgumentError, "language cannot change after new/1"
    end
  end

  defp put_option(doc, :sanitize, nil), do: put_raw(doc, :sanitize, nil)

  defp put_option(%{language: language} = doc, :sanitize, value)
       when is_list(value) and not is_nil(language) do
    put_raw(doc, :sanitize, Markup.Sanitize.merge(language, get_option(doc, :sanitize), value))
  end

  defp put_option(doc, :assigns, value) when is_map(value) or is_list(value) do
    put_raw(doc, :assigns, Map.merge(get_option(doc, :assigns, %{}), Map.new(value)))
  end

  defp put_option(_doc, key, value) when key in [:sanitize, :assigns] do
    raise ArgumentError, "invalid value for option #{inspect(key)}: #{inspect(value)}"
  end

  defp put_option(doc, key, value) do
    cond do
      MapSet.member?(Map.get(doc.private, :language_builtin, MapSet.new()), key) ->
        put_raw(doc, key, merge_language_option(doc, key, value))

      MapSet.member?(doc.registered_options, key) ->
        put_raw(doc, key, value)

      true ->
        raise ArgumentError, "unknown option #{inspect(key)}"
    end
  end

  defp merge_language_option(%{language: language} = doc, key, value) do
    current = get_option(doc, key)

    merged =
      if Languages.exports?(language, :merge_option, 3),
        do: language.merge_option(key, current, value),
        else: default_merge(current, value)

    entry = Keyword.fetch!(language.options_schema(), key)

    case Keyword.fetch(entry, :keys) do
      {:ok, keys} -> NimbleOptions.validate!(merged, keys)
      :error -> NimbleOptions.validate!([{key, merged}], [{key, entry}]) |> Keyword.fetch!(key)
    end
  end

  defp default_merge(current, value) do
    if keyword?(current || []) and keyword?(value),
      do: deep_merge(current || [], value),
      else: value
  end

  defp deep_merge(left, right) do
    Keyword.merge(left, right, fn _key, l, r ->
      if keyword?(l) and keyword?(r) and l != [] and r != [], do: deep_merge(l, r), else: r
    end)
  end

  defp keyword?(value), do: is_list(value) and Keyword.keyword?(value)

  defp put_raw(doc, key, value), do: %{doc | options: Keyword.put(doc.options, key, value)}

  @doc """
  Attaches plugins: `module` calls `module.attach(doc, [])`, `{module, opts}`
  calls `module.attach(doc, opts)`, and a 1-arity function gets called with the doc.
  """
  @spec put_plugins(t(), [plugin()]) :: t()
  def put_plugins(%__MODULE__{} = doc, plugins) when is_list(plugins) do
    Enum.reduce(plugins, doc, fn
      fun, acc when is_function(fun, 1) -> fun.(acc)
      {module, opts}, acc when is_atom(module) and is_list(opts) -> module.attach(acc, opts)
      module, acc when is_atom(module) -> module.attach(acc, [])
      other, _ -> raise ArgumentError, "invalid plugin: #{inspect(other)}"
    end)
  end

  @doc "Returns an option value."
  @spec get_option(t(), atom(), term()) :: term()
  def get_option(%__MODULE__{} = doc, key, default \\ nil) when is_atom(key) do
    Keyword.get(doc.options, key, default)
  end

  @doc "Adds one assign."
  @spec assign(t(), atom(), term()) :: t()
  def assign(%__MODULE__{} = doc, key, value) when is_atom(key),
    do: put_options(doc, assigns: %{key => value})

  @doc "Merges assigns from a map or keyword list."
  @spec assign(t(), map() | keyword()) :: t()
  def assign(%__MODULE__{} = doc, assigns) when is_map(assigns) or is_list(assigns),
    do: put_options(doc, assigns: assigns)

  @doc "Appends named steps to the pipeline."
  @spec append_steps(t(), keyword(step())) :: t()
  def append_steps(%__MODULE__{} = doc, steps) do
    %{doc | steps: doc.steps ++ steps, current_steps: doc.current_steps ++ Keyword.keys(steps)}
  end

  @doc "Prepends named steps to the pipeline."
  @spec prepend_steps(t(), keyword(step())) :: t()
  def prepend_steps(%__MODULE__{} = doc, steps) do
    %{doc | steps: steps ++ doc.steps, current_steps: Keyword.keys(steps) ++ doc.current_steps}
  end

  @doc "Stops the pipeline so no more steps run. The document still renders."
  @spec halt(t()) :: t()
  def halt(%__MODULE__{} = doc), do: %{doc | halted: true}

  @doc "Stops the pipeline with an exception; rendering returns `{:error, exception}`."
  @spec halt(t(), Exception.t()) :: {t(), Exception.t()}
  def halt(%__MODULE__{} = doc, %_{__exception__: true} = exception),
    do: {%{doc | halted: true}, exception}

  @doc "Stores private (plugin-internal) data."
  @spec put_private(t(), atom(), term()) :: t()
  def put_private(%__MODULE__{} = doc, key, value) when is_atom(key),
    do: %{doc | private: Map.put(doc.private, key, value)}

  @doc "Reads private data."
  @spec get_private(t(), atom(), term()) :: term()
  def get_private(%__MODULE__{} = doc, key, default \\ nil) when is_atom(key),
    do: Map.get(doc.private, key, default)

  @doc "Updates private data with `fun`, starting from `default`."
  @spec update_private(t(), atom(), term(), (term() -> term())) :: t()
  def update_private(%__MODULE__{} = doc, key, default, fun)
      when is_atom(key) and is_function(fun, 1),
      do: %{doc | private: Map.update(doc.private, key, default, fun)}

  @doc "Sets source to be parsed by `run/1`."
  @spec put_source(t(), String.t() | nil) :: t()
  def put_source(%__MODULE__{} = doc, source) when is_binary(source) or is_nil(source),
    do: %{doc | source: source}

  @doc """
  Runs the pipeline. Any pending `source` is parsed with the document's language
  and appended to `nodes`, then the pending steps run in order until one halts.

  If parsing fails, you get `{document, exception}` back with `source` cleared.
  """
  @spec run(t()) :: t() | {t(), Exception.t()}
  def run(%__MODULE__{source: source, language: language} = doc) when is_binary(source) do
    if is_nil(language), do: raise(ArgumentError, "cannot parse a document without a language")

    case language.parse(source, doc) do
      {:ok, nodes} -> do_run(%{doc | nodes: doc.nodes ++ nodes, source: nil})
      {:error, exception} -> {%{doc | source: nil}, exception}
    end
  end

  def run(%__MODULE__{} = doc), do: do_run(doc)

  defp do_run(%__MODULE__{current_steps: []} = doc), do: doc

  defp do_run(%__MODULE__{current_steps: [name | rest]} = doc) do
    case run_step(Keyword.fetch!(doc.steps, name), doc) do
      {%__MODULE__{} = doc, exception} -> {%{doc | current_steps: []}, exception}
      %__MODULE__{halted: true} = doc -> %{doc | current_steps: []}
      %__MODULE__{} = doc -> do_run(%{doc | current_steps: rest})
    end
  end

  defp run_step(step, doc) when is_function(step, 1), do: step.(doc)

  defp run_step({m, f, a}, doc) when is_atom(m) and is_atom(f) and is_list(a),
    do: apply(m, f, [doc | a])

  @doc "Applies `fun` to every node matching `selector` (post-order)."
  @spec update_nodes(t(), selector(), (struct() -> struct())) :: t()
  def update_nodes(%__MODULE__{} = doc, selector, fun) when is_function(fun, 1) do
    match? = DocAccess.matcher(selector, DocAccess.namespace(doc))

    Traversal.traverse_and_update(doc, fn node -> if match?.(node), do: fun.(node), else: node end)
  end

  @doc """
  Wraps a node or a list of nodes in a document of `language` (an id such as
  `:djot` or a language module).
  """
  @spec wrap(struct() | [struct()], atom()) :: t()
  def wrap(node_or_nodes, language) do
    %{new(Languages.fetch!(language)) | nodes: List.wrap(node_or_nodes)}
  end

  @doc "Inserts `node` at the `:top` (default) or `:bottom` of the document root."
  @spec put_node_in_document_root(t(), struct(), :top | :bottom) :: t()
  def put_node_in_document_root(doc, node, position \\ :top)

  def put_node_in_document_root(%__MODULE__{} = doc, node, :top),
    do: %{doc | nodes: [node | doc.nodes]}

  def put_node_in_document_root(%__MODULE__{} = doc, node, :bottom),
    do: %{doc | nodes: doc.nodes ++ [node]}

  defimpl Enumerable do
    def count(_), do: {:error, __MODULE__}
    def member?(_, _), do: {:error, __MODULE__}
    def slice(_), do: {:error, __MODULE__}
    defdelegate reduce(node, acc, fun), to: Markup.Node.Protocols
  end

  defimpl Collectable do
    def into(doc) do
      collector = fn
        acc, {:cont, node} -> [node | acc]
        acc, :done -> %{doc | nodes: doc.nodes ++ Enum.reverse(acc)}
        _acc, :halt -> :ok
      end

      {[], collector}
    end
  end
end
