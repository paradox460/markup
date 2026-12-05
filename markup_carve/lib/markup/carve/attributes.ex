defmodule Markup.Carve.Attributes do
  @moduledoc """
  A node's attributes, as carve's tree carries them.

    * `id` - the `#id`, or `nil`
    * `classes` - the `.class` names, in order
    * `key_values` - other `key=value` pairs, in written order, as
      `{key, value}` tuples with string keys

  Every function accepts `nil` as an empty set and returns a struct.
  """

  defstruct id: nil, classes: [], key_values: []

  @type t :: %__MODULE__{
          id: String.t() | nil,
          classes: [String.t()],
          key_values: [{String.t(), String.t()}]
        }

  @doc """
  Returns the value for `key`: the id for `"id"`, the classes joined with a
  space for `"class"`, and the key/value entry for anything else. Returns `nil`
  when the key isn't set.

      iex> attrs = %Markup.Carve.Attributes{id: "x", classes: ["a", "b"], key_values: [{"k", "v"}]}
      iex> Markup.Carve.Attributes.get(attrs, "class")
      "a b"
      iex> Markup.Carve.Attributes.get(attrs, "id")
      "x"
      iex> Markup.Carve.Attributes.get(attrs, "k")
      "v"
      iex> Markup.Carve.Attributes.get(nil, "class")
      nil
  """
  @spec get(t() | nil, String.t()) :: String.t() | nil
  def get(nil, _key), do: nil
  def get(%__MODULE__{id: id}, "id"), do: id
  def get(%__MODULE__{classes: []}, "class"), do: nil
  def get(%__MODULE__{classes: classes}, "class"), do: Enum.join(classes, " ")

  def get(%__MODULE__{key_values: kv}, key) do
    case List.keyfind(kv, key, 0) do
      {_, value} -> value
      nil -> nil
    end
  end

  @doc """
  Sets `key`. `"class"` replaces the classes with the whitespace-split value; a
  new key is appended, an existing one keeps its place.

      iex> Markup.Carve.Attributes.put(nil, "class", "a b")
      %Markup.Carve.Attributes{classes: ["a", "b"]}
      iex> Markup.Carve.Attributes.put(%Markup.Carve.Attributes{id: "x"}, "k", "v")
      %Markup.Carve.Attributes{id: "x", key_values: [{"k", "v"}]}
  """
  @spec put(t() | nil, String.t(), String.t()) :: t()
  def put(attrs, key, value) do
    attrs = attrs || %__MODULE__{}

    case key do
      "id" -> %{attrs | id: value}
      "class" -> %{attrs | classes: String.split(value)}
      key -> %{attrs | key_values: put_kv(attrs.key_values, key, value)}
    end
  end

  @doc """
  Removes `key`.

      iex> Markup.Carve.Attributes.delete(%Markup.Carve.Attributes{id: "x", classes: ["a"]}, "class")
      %Markup.Carve.Attributes{id: "x"}
  """
  @spec delete(t() | nil, String.t()) :: t()
  def delete(attrs, key) do
    attrs = attrs || %__MODULE__{}

    case key do
      "id" -> %{attrs | id: nil}
      "class" -> %{attrs | classes: []}
      key -> %{attrs | key_values: List.keydelete(attrs.key_values, key, 0)}
    end
  end

  @doc """
  Appends a class.

      iex> Markup.Carve.Attributes.add_class(%Markup.Carve.Attributes{classes: ["a"]}, "b")
      %Markup.Carve.Attributes{classes: ["a", "b"]}
  """
  @spec add_class(t() | nil, String.t()) :: t()
  def add_class(attrs, class) do
    attrs = attrs || %__MODULE__{}
    %{attrs | classes: attrs.classes ++ [class]}
  end

  @doc """
  Returns `true` for `nil` or an attribute set with nothing in it.

      iex> Markup.Carve.Attributes.empty?(nil)
      true
      iex> Markup.Carve.Attributes.empty?(%Markup.Carve.Attributes{id: "x"})
      false
  """
  @spec empty?(t() | nil) :: boolean()
  def empty?(nil), do: true
  def empty?(%__MODULE__{} = attrs), do: attrs == %__MODULE__{}

  defp put_kv(kv, key, value) do
    if List.keymember?(kv, key, 0),
      do: List.keyreplace(kv, key, 0, {key, value}),
      else: kv ++ [{key, value}]
  end
end
