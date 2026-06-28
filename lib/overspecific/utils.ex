defmodule Overspecific.Utils do
  @moduledoc """
  Convenience helpers shared across the codebase.

  `use Overspecific.Utils` imports the helpers defined here so they can be called
  without a module prefix inside the calling module.
  """

  defmacro __using__(_opts) do
    quote do
      import Overspecific.Utils, only: [keyword_opts: 2, ternary: 3]
    end
  end

  @doc """
  Validates a keyword list against an allowed set of keys, then sorts
  the result by key.

  This wraps `Keyword.validate!/2` and sorts the returned keyword list
  by key so it can be destructure-bound in a fixed order. Always `use
  Overspecific.Utils` so `keyword_opts/2` is in scope:

      use Overspecific.Utils

      [option_a: option_a, option_b: option_b] =
        keyword_opts(opts, [:option_b, option_a: nil])

  `values` follows the same shape as `Keyword.validate!/2`: a list of
  atoms (keys with no default) or `{key, default}` tuples.

  ## Examples

      iex> Overspecific.Utils.keyword_opts([], [b: 2, a: 1])
      [a: 1, b: 2]

      iex> Overspecific.Utils.keyword_opts([two: 3], [one: 1, two: 2])
      [one: 1, two: 3]

      iex> Overspecific.Utils.keyword_opts([one: 1], [:one, two: 2])
      [one: 1, two: 2]

      iex> Overspecific.Utils.keyword_opts([], [:one, two: 2])
      [two: 2]

      iex> Overspecific.Utils.keyword_opts([three: 3], [one: 1, two: 2])
      ** (ArgumentError) unknown keys [:three] in [three: 3], the allowed keys are: [:one, :two]

      iex> Overspecific.Utils.keyword_opts([one: 1, two: 2, one: 1], [:one, :two])
      ** (ArgumentError) duplicate keys [:one] in [one: 1, two: 2, one: 1]

  """
  @spec keyword_opts(keyword(), [atom() | {atom(), term()}]) :: keyword()
  def keyword_opts(keyword, values) do
    keyword
    |> Keyword.validate!(values)
    |> Enum.sort()
  end

  @doc """
  Returns `true_expr` when `test_expr` is truthy, otherwise `false_expr`.

  A multi-line `if` as a macro, so it can be used as an expression
  where a single-line `if` would otherwise tempt you.

  ## Examples

      iex> Overspecific.Utils.ternary(true, :yes, :no)
      :yes

      iex> Overspecific.Utils.ternary(false, :yes, :no)
      :no

      iex> Overspecific.Utils.ternary(nil, :yes, :no)
      :no

  """
  @spec ternary(term(), term(), term()) :: term()
  defmacro ternary(test_expr, true_expr, false_expr) do
    quote do
      if unquote(test_expr) do
        unquote(true_expr)
      else
        unquote(false_expr)
      end
    end
  end
end
