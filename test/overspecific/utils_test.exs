defmodule Overspecific.UtilsTest do
  use ExUnit.Case, async: true

  doctest Overspecific.Utils, import: true

  test "use Overspecific.Utils imports keyword_opts directly" do
    defmodule Direct do
      use Overspecific.Utils

      @spec build(keyword()) :: keyword()
      def build(opts), do: keyword_opts(opts, b: 2, a: 1)
    end

    assert Direct.build(b: 9) == [a: 1, b: 9]
  end
end
