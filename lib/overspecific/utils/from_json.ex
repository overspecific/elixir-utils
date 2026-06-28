defmodule Overspecific.Utils.FromJson do
  @moduledoc """
  Helpers for building structs from JSON maps with validation.

  Always `alias` this module when using it, for consistency.

  ## Writing `from_json` for a struct

  Implement `from_json/1` on your struct module (takes a `T.lax_json()` map).
  Use `extract/2` with a keyword list of field results.

  ### Field rules

  - **required strings** -- `string(attrs["key"])`
  - **required integers** -- `integer(attrs["key"])`
  - **required numbers** -- `number(attrs["key"])`
  - **required booleans** -- `boolean(attrs["key"])`
  - **optional fields** (nil-able) -- `attrs["key"]` directly, or `any(attrs["key"])`
  - **nested structs** -- `object(attrs["key"], Module)` (nil yields `{:ok, nil}`)
  - **lists of structs** -- `list(attrs["key"] || [], Module)` (nil yields `{:ok, nil}`)

  ## Example

      defmodule Person do
        use Overspecific.Utils.TypedStruct
        alias Overspecific.Utils.FromJson

        deftypedstruct(
          name: String.t(),
          age: non_neg_integer(),
          email: nil | String.t() \\ nil,
          address: nil | Address.t() \\ nil,
          tags: nil | [String.t()] \\ nil
        )

        @spec from_json(map()) :: T.result(t())
        def from_json(attrs) do
          FromJson.extract(__MODULE__,
            name: FromJson.string(attrs["name"]),
            age: FromJson.integer(attrs["age"]),
            email: attrs["email"],
            address: FromJson.object(attrs["address"], Address),
            tags: attrs["tags"]
          )
        end
      end

  The `from_json/1` function returns `{:ok, struct}` or
  `{:error, %{field => FromJsonError.t(), ...}}`.
  """

  alias Overspecific.Utils.Types, as: T

  use Overspecific.Utils.TypedStruct
  use Overspecific.Utils.Result

  defmodule FromJsonError do
    @moduledoc "Error when a JSON value cannot be parsed into the expected type."

    @type code :: :invalid | :absent

    deftypedexception(
      code: code() \\ :invalid,
      message: String.t() \\ "",
      value: term() \\ nil
    )

    @spec make(code(), String.t(), term()) :: t()
    def make(code, message, value \\ nil) do
      %__MODULE__{
        code: code,
        message: message,
        value: value
      }
    end

    @spec invalid(T.json_types() | :integer, term()) :: t()
    def invalid(expected_type, actual_value) do
      make(
        :invalid,
        "expected #{to_string(expected_type)}, got #{inspect(actual_value)}",
        actual_value
      )
    end

    @spec absent() :: t()
    def absent do
      make(:absent, "")
    end

    @spec prefix_message(t(), String.t()) :: t()
    def prefix_message(%__MODULE__{} = error, prefix) do
      %{error | message: prefix <> ": " <> error.message}
    end
  end

  @doc """
  Validates that a value is a string.

  ## Examples

      iex> string("hello")
      {:ok, "hello"}

      iex> string(42)
      {:error, %Overspecific.Utils.FromJson.FromJsonError{code: :invalid, message: "expected string, got 42", value: 42}}

      iex> string(nil)
      {:error, %Overspecific.Utils.FromJson.FromJsonError{code: :invalid, message: "expected string, got nil", value: nil}}

  """
  @spec string(term()) :: T.result(String.t())
  def string(value) when is_binary(value) do
    success(value)
  end

  def string(value) do
    error(FromJsonError.invalid(:string, value))
  end

  @doc """
  Validates that a value is an integer.

  ## Examples

      iex> integer(42)
      {:ok, 42}

      iex> integer("not an int")
      {:error, %Overspecific.Utils.FromJson.FromJsonError{code: :invalid, message: ~s(expected integer, got "not an int"), value: "not an int"}}

  """
  @spec integer(term()) :: T.result(integer())
  def integer(value) when is_integer(value) do
    success(value)
  end

  def integer(value) do
    error(FromJsonError.invalid(:integer, value))
  end

  @doc """
  Validates that a value is a number (integer or float).

  ## Examples

      iex> number(3.14)
      {:ok, 3.14}

      iex> number("nope")
      {:error, %Overspecific.Utils.FromJson.FromJsonError{code: :invalid, message: ~s(expected number, got "nope"), value: "nope"}}

  """
  @spec number(term()) :: T.result(number())
  def number(value) when is_number(value) do
    success(value)
  end

  def number(value) do
    error(FromJsonError.invalid(:number, value))
  end

  @doc """
  Validates that a value is a boolean.

  ## Examples

      iex> boolean(true)
      {:ok, true}

      iex> boolean("yes")
      {:error, %Overspecific.Utils.FromJson.FromJsonError{code: :invalid, message: ~s(expected boolean, got "yes"), value: "yes"}}

  """
  @spec boolean(term()) :: T.result(boolean())
  def boolean(value) when is_boolean(value) do
    success(value)
  end

  def boolean(value) do
    error(FromJsonError.invalid(:boolean, value))
  end

  @doc """
  Passes through any value as `{:ok, value}`, including nil.

  Use for optional fields that don't need type validation.

  ## Examples

      iex> any("hello")
      {:ok, "hello"}

      iex> any(nil)
      {:ok, nil}

  """
  @spec any(term()) :: T.success(term())
  def any(value) do
    success(value)
  end

  @doc """
  Parses a nested struct via its `from_json/1`.

  Returns `{:ok, nil}` when the input is nil.

  ## Examples

      iex> object(nil, SomeModule)
      {:ok, nil}

  """
  @spec object(nil | map(), module()) :: T.result(nil | struct())
  def object(nil, _module) do
    success(nil)
  end

  def object(data, module) when is_map(data) do
    module.from_json(data)
  end

  @doc """
  Parses a list of structs via `from_json/1`.

  Returns `{:ok, nil}` when the input is nil.
  Stops at the first error.

  ## Examples

      iex> list(nil, SomeModule)
      {:ok, nil}

  """
  @spec list(nil | list(), module()) :: T.result(nil | list(struct()))
  def list(nil, _module) do
    success(nil)
  end

  def list(data, module) when is_list(data) do
    collect_list_results(data, module, 0, [])
  end

  defp collect_list_results([], _module, _index, acc) do
    success(Enum.reverse(acc))
  end

  defp collect_list_results([item | rest], module, index, acc) do
    case module.from_json(item) do
      success(value) ->
        collect_list_results(rest, module, index + 1, [value | acc])

      error(_reason) = err ->
        error(
          FromJsonError.prefix_message(
            unwrap_error(err),
            "while building list, index #{index}"
          )
        )
    end
  end

  @doc """
  Builds a struct from a keyword list of field results.

  Each value may be:
  - `{:ok, value}` -- the value is used for that field
  - `{:error, reason}` -- collected as an error
  - any other value -- used directly (for optional pass-through fields)

  If any field has an error, returns `{:error, %{field => FromJsonError.t(), ...}}`.
  Otherwise returns `{:ok, %struct_module{...}}`.

  ## Examples

      iex> extract(Foo, name: string("Alice"), age: {:ok, 42})
      {:ok, %Foo{name: "Alice", age: 42}}

      iex> extract(Foo, name: string(42), age: {:ok, 42})
      {:error, %{name: %FromJsonError{code: :invalid, message: "expected string, got 42", value: 42}}}

  """
  @spec extract(module(), keyword()) :: T.result(struct())
  def extract(struct_module, fields) when is_list(fields) do
    {errors, values} =
      Enum.reduce(fields, {[], []}, fn {key, value}, {errors, values} ->
        case value do
          error({:error, _reason}) = err ->
            {[{key, unwrap_error(err)} | errors], values}

          success(unwrapped) ->
            {errors, [{key, unwrapped} | values]}

          other ->
            {errors, [{key, other} | values]}
        end
      end)

    if Enum.empty?(errors) do
      success(struct(struct_module, values))
    else
      error(Map.new(errors))
    end
  end

  defp unwrap_error({:error, reason}) do
    reason
  end
end
