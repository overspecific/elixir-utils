defmodule Overspecific.Utils.Result do
  @moduledoc """
  Macros for creating standard result tuples.

  Use `success()` for `:ok`, `success(value)` for `{:ok, value}`,
  and `error(reason)` for `{:error, reason}`.

  Use `check(test_expr, reason_expr)` to turn a boolean condition into
  a result tuple: `success()` when `test_expr` is truthy, otherwise
  `error(reason_expr)`.
  """

  @type success :: :ok
  @type success(value) :: {:ok, value}
  @type error(reason) :: {:error, reason}
  @type result :: result_e(any())
  @type result(value) :: result_e(value, any())
  @type result_e(reason) :: success() | error(reason)
  @type result_e(value, reason) :: success(value) | error(reason)

  defmacro __using__(_opts) do
    quote do
      alias Overspecific.Utils.Result
      import Overspecific.Utils.Result, only: [success: 0, success: 1, error: 1, check: 2]
    end
  end

  defmacro success do
    quote do
      :ok
    end
  end

  defmacro success(value) do
    quote do
      {:ok, unquote(value)}
    end
  end

  defmacro error(reason) do
    quote do
      {:error, unquote(reason)}
    end
  end

  @doc """
  Returns `success()` when `test_expr` is truthy, otherwise
  `error(reason_expr)`.

  A multi-line `if` as a macro, so it can be used as an expression
  where a single-line `if` would otherwise tempt you.
  """
  @spec check(term(), term()) :: Macro.t()
  defmacro check(test_expr, reason_expr) do
    quote do
      if unquote(test_expr) do
        success()
      else
        error(unquote(reason_expr))
      end
    end
  end

  @doc """
  Maps `enumerable` with `fun`, collecting each successful value into a list.

  `fun` must return a result tuple (`success(value)` or `error(reason)`).
  Stops at the first error and returns it; otherwise returns
  `success([mapped_values])` with the results in input order.
  """
  @spec map_while(Enumerable.t(a), (a -> result(b))) :: result([b]) when a: term(), b: term()
  def map_while(enumerable, fun) do
    result =
      Enum.reduce_while(enumerable, success([]), fn item, success(acc) ->
        case fun.(item) do
          success(value) -> {:cont, success([value | acc])}
          error(_reason) = e -> {:halt, e}
        end
      end)

    case result do
      success(reversed) -> success(Enum.reverse(reversed))
      error(_reason) = e -> e
    end
  end
end
