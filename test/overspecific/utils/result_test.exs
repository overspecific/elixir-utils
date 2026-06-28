defmodule Overspecific.Utils.ResultTest do
  use ExUnit.Case, async: true
  use Overspecific.Utils.Result
  alias Overspecific.Utils.Types, as: T

  defmodule TestHelper do
    use Overspecific.Utils.Result
    alias Overspecific.Utils.Types, as: T

    @spec ok_tuple() :: T.success()
    def ok_tuple, do: success()
    @spec ok_value_tuple(term()) :: T.success(term())
    def ok_value_tuple(value), do: success(value)
    @spec error_tuple(term()) :: T.error(term())
    def error_tuple(reason), do: error(reason)
    @spec check_result(boolean(), term()) :: T.result_e(term())
    def check_result(test, reason), do: check(test, reason)
  end

  test "success/0 returns :ok" do
    assert TestHelper.ok_tuple() == :ok
  end

  test "success/1 returns {:ok, value}" do
    assert TestHelper.ok_value_tuple("foo") == {:ok, "foo"}
    assert TestHelper.ok_value_tuple(42) == {:ok, 42}
  end

  test "error/1 returns {:error, reason}" do
    assert TestHelper.error_tuple(:not_found) == {:error, :not_found}
    assert TestHelper.error_tuple("something went wrong") == {:error, "something went wrong"}
  end

  test "results can be pattern matched as standard tuples" do
    {:ok, val} = TestHelper.ok_value_tuple("hello")
    assert val == "hello"

    {:error, reason} = TestHelper.error_tuple(:gone)
    assert reason == :gone
  end

  test "map_while/2 collects all successful values in order" do
    assert success([2, 4, 6]) =
             Overspecific.Utils.Result.map_while([1, 2, 3], fn n -> success(n * 2) end)
  end

  test "map_while/2 returns the first error and stops" do
    fun = fn
      n when n < 2 -> success(n)
      _n -> error(:too_big)
    end

    assert error(:too_big) = Overspecific.Utils.Result.map_while([1, 2, 3], fun)
  end

  test "map_while/2 returns success([]) for an empty enumerable" do
    assert success([]) = Overspecific.Utils.Result.map_while([], fn _n -> success(1) end)
  end

  test "check/2 returns success when the test is truthy" do
    assert TestHelper.check_result(true, :nope) == :ok
  end

  test "check/2 returns error when the test is falsy" do
    assert TestHelper.check_result(false, :nope) == {:error, :nope}
    assert TestHelper.check_result(nil, :nope) == {:error, :nope}
  end
end
