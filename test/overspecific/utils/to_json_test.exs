defmodule Overspecific.Utils.ToJsonTest do
  use ExUnit.Case, async: true

  doctest Overspecific.Utils.ToJson, import: true
  alias Overspecific.Utils.ToJson
  alias Overspecific.Utils.ToJson.ToJsonError
  alias Overspecific.Utils.Types, as: T

  defmodule TestStruct do
    defstruct [:name, :age]

    alias Overspecific.Utils.ToJson
    alias Overspecific.Utils.Types, as: T

    @spec to_json(%__MODULE__{}) :: T.json_object()
    def to_json(%__MODULE__{} = s) do
      ToJson.object!(
        name: ToJson.string(s.name),
        age: ToJson.number(s.age)
      )
    end
  end

  describe "object/1" do
    test "delegates to to_json for structs" do
      assert ToJson.object(%TestStruct{name: "Alice", age: 42}) == %{
               "name" => "Alice",
               "age" => 42
             }
    end
  end

  describe "array/2" do
    test "stops at first error" do
      {:ok, agent} = Agent.start_link(fn -> 0 end)

      result =
        ToJson.array(["a", 42, 99], fn item ->
          Agent.update(agent, &(&1 + 1))

          if is_binary(item) do
            item
          else
            ToJsonError.invalid(:string, item)
          end
        end)

      assert %ToJsonError{code: :invalid} = result
      assert result.message == "while building array, index 1: expected string, got 42"
      assert Agent.get(agent, & &1) == 2
    end
  end
end
