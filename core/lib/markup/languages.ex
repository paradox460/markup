defmodule Markup.Languages do
  @moduledoc """
  Discovers installed `Markup.Language` modules.

  A language package lists its modules under `:markup_languages` in its
  application env (see `Markup.Language`). `config :markup, languages: [...]`
  adds modules explicitly. The result is not cached, because loaded
  applications change while a project compiles.
  """

  alias Markup.Error

  @doc "Every installed language module, deduplicated and sorted by id."
  @spec all() :: [module()]
  def all do
    explicit = Application.get_env(:markup, :languages, [])

    discovered =
      for {app, _, _} <- Application.loaded_applications(),
          module <- Application.get_env(app, :markup_languages, []),
          do: module

    (explicit ++ discovered)
    |> Enum.uniq()
    |> Enum.sort_by(& &1.id())
  end

  @doc "Finds an installed language by id or module."
  @spec fetch(atom()) :: {:ok, module()} | {:error, Error.t()}
  def fetch(id_or_module) when is_atom(id_or_module) do
    languages = all()

    found =
      if id_or_module in languages,
        do: id_or_module,
        else: Enum.find(languages, &(&1.id() == id_or_module))

    case found do
      nil ->
        {:error,
         %Error{
           reason: {:unknown_language, id_or_module},
           message:
             "unknown markup language #{inspect(id_or_module)}; installed: #{inspect(Enum.map(languages, & &1.id()))}"
         }}

      module ->
        {:ok, module}
    end
  end

  @doc """
  Resolves the language for `opts` and an optional document. Precedence:
  `opts[:language]`, `doc.language`, `config :markup, :default_language`,
  then the only installed language. Raises `Markup.Error` otherwise.
  """
  @spec resolve(keyword(), Markup.Document.t() | nil) :: module()
  def resolve(opts, doc) do
    requested = Keyword.get(opts, :language)

    case {requested, doc} do
      {nil, %{language: language}} when not is_nil(language) ->
        language

      {nil, _} ->
        default()

      {requested, %{language: language}} when not is_nil(language) ->
        module = fetch!(requested)

        if module != language do
          raise ArgumentError, "document is #{language.id()}, not #{module.id()}"
        end

        module

      {requested, _} ->
        fetch!(requested)
    end
  end

  defp default do
    case Application.get_env(:markup, :default_language) do
      nil -> single!()
      id -> fetch!(id)
    end
  end

  defp single! do
    case all() do
      [module] -> module
      [] -> raise no_languages()
      many -> raise ambiguous(many)
    end
  end

  @doc false
  def fetch!(id) do
    case fetch(id) do
      {:ok, module} -> module
      {:error, e} -> raise e
    end
  end

  @doc false
  def no_languages do
    %Error{
      reason: :no_languages,
      message:
        ~s(no markup language installed; add a package such as {:markup_markdown, "~> 0.1"} to your deps)
    }
  end

  defp ambiguous(languages) do
    ids = Enum.map_join(languages, ", ", &inspect(&1.id()))

    %Error{
      reason: :ambiguous_language,
      message:
        "several markup languages are installed (#{ids}); pass language: or config :markup, default_language:"
    }
  end

  @doc false
  # Optional callbacks need the module loaded before function_exported?/3.
  def exports?(module, fun, arity) do
    Code.ensure_loaded?(module) and function_exported?(module, fun, arity)
  end
end
