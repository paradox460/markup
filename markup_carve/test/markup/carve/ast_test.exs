# test/fixtures/ast-schema.json is spec-data/ast-schema.json from carve-rs 0.2.0
# (markup-carve/carve commit 8d4bd6530fece8d0ba2823f426faf373464f5ec9).
defmodule Markup.Carve.ASTTest do
  use ExUnit.Case, async: true

  @schema "test/fixtures/ast-schema.json" |> File.read!() |> JSON.decode!()
  @corpus File.read!("test/fixtures/corpus.crv")

  test "every schema node type has a struct with exactly its fields" do
    types =
      for {_name, %{"properties" => %{"type" => %{"const" => type}} = props}} <- @schema["$defs"],
          type != "document",
          do: {type, props |> Map.keys() |> Elixir.List.delete("type") |> Enum.sort()}

    assert length(types) == length(Markup.Carve.Nodes.modules()) - 2

    for {type, keys} <- types do
      module = Markup.Carve.Nodes.module_for(type)
      assert module, "no struct for #{type}"
      spec_keys = Markup.Carve.Nodes.spec(module).fields |> Enum.map(&elem(&1, 1)) |> Enum.sort()
      assert spec_keys == keys, "fields differ for #{type}"
    end
  end

  for positions <- [false, true] do
    test "decode then encode is the identity on the corpus (positions: #{positions})" do
      doc = Markup.new(language: :carve, parse: [positions: unquote(positions)])

      {:ok, json} =
        Markup.Carve.Native.parse(@corpus, Markup.Carve.Renderer.native_options(doc))

      {:ok, nodes} = Markup.Carve.AST.decode(json)
      {:ok, json2, raws} = Markup.Carve.AST.encode(nodes, :html, false)
      assert raws == %{}
      assert JSON.decode!(json2)["children"] == JSON.decode!(json)["children"]
    end
  end

  test "parse shape" do
    assert Markup.parse_document!("Hello *world*", language: :carve).nodes == [
             %Markup.Carve.Paragraph{
               nodes: [
                 %Markup.Carve.Text{literal: "Hello "},
                 %Markup.Carve.Strong{nodes: [%Markup.Carve.Text{literal: "world"}]}
               ]
             }
           ]
  end

  test "unknown types and fields are errors" do
    assert {:error, %Markup.Carve.Error{reason: {:unknown_ast_type, "nope"}}} =
             Markup.Carve.AST.decode(
               ~s({"type":"document","srcByteLength":0,"children":[{"type":"nope"}]})
             )

    assert {:error, %Markup.Carve.Error{reason: {:unknown_ast_field, "text", "x"}}} =
             Markup.Carve.AST.decode(
               ~s({"type":"document","srcByteLength":0,"children":[{"type":"text","value":"a","x":1}]})
             )
  end
end
