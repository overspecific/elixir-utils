defmodule Overspecific.Utils.TypedStructTest do
  use ExUnit.Case, async: true

  defmodule User do
    use Overspecific.Utils.TypedStruct

    deftypedstruct(
      name: String.t(),
      email: String.t(),
      age: integer() \\ 0,
      role: :member | :admin \\ :member
    )
  end

  test "required fields are enforced" do
    actual =
      User.__struct__()
      |> Map.keys()
      |> :lists.sort()

    expected =
      ~w[__struct__ age email name role]a
      |> :lists.sort()

    assert actual == expected
  end

  test "required fields allow compile-time creation" do
    %User{name: "Alice", email: "alice@example.com"}
  end

  test "optional fields have their defaults" do
    user = %User{name: "Alice", email: "alice@example.com"}
    assert user.age == 0
    assert user.role == :member
  end

  test "optional fields can be overridden" do
    user = %User{name: "Alice", email: "alice@example.com", age: 42, role: :admin}
    assert user.age == 42
    assert user.role == :admin
  end

  defmodule OnlyOptionals do
    use Overspecific.Utils.TypedStruct

    deftypedstruct(
      x: integer() \\ 1,
      y: integer() \\ 2
    )
  end

  test "no enforced keys when all fields have defaults" do
    assert %OnlyOptionals{} == %OnlyOptionals{x: 1, y: 2}
  end

  describe "deftypedexception" do
    defmodule MyError do
      use Overspecific.Utils.TypedStruct

      deftypedexception(
        message: String.t() \\ "",
        code: integer() \\ 0
      )
    end

    test "creates an exception struct with defaults" do
      ex = %MyError{}
      assert is_exception(ex)
      assert ex.message == ""
      assert ex.code == 0
    end

    test "fields can be overridden" do
      ex = %MyError{message: "oops", code: 42}
      assert ex.message == "oops"
      assert ex.code == 42
    end

    test "supports raise/1" do
      assert_raise MyError, fn ->
        raise MyError, message: "something went wrong"
      end
    end

    test "missing defaults cause compile error" do
      assert_raise CompileError, ~r/missing: :reason/, fn ->
        defmodule MissingDefaultError do
          use Overspecific.Utils.TypedStruct

          deftypedexception(reason: String.t())
        end
      end
    end
  end
end
