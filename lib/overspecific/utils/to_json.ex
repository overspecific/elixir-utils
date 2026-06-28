defmodule Overspecific.Utils.ToJson do
  @moduledoc """
  Helpers for converting structs to JSON-safe maps.

  Always `alias` this module when using it, for consistency.

  ## Writing `to_json` for a struct

  Implement `to_json/1` on your struct module (takes `%__MODULE__{}`).
  Build the result with `object!/1`, passing a keyword list of fields.

  ### Field rules

  - **required strings** -- wrap in `string/1`
  - **optional strings** (nil-able) -- `string/1 |> omit_nil/1`
  - **numbers, booleans, arbitrary JSON** -- pass through directly
  - **optional scalars** (nil-able numbers etc.) -- `omit_nil/1` alone
  - **sub-structs** -- `object/1` (returns the underlying map via its `to_json/1`)
  - **optional sub-structs** -- `object/1 |> or_nil/1` (if nil means absent from output)
  - **lists of sub-structs** -- `array/2` with the struct module as mapper
  - **optional lists** -- `array/2 |> omit_nil/1`

  ### Example

      defmodule MyStruct do
        use Overspecific.Utils.TypedStruct
        alias Overspecific.Utils.ToJson

        deftypedstruct(
          name: String.t(),
          age: non_neg_integer(),
          email: nil | String.t() \\ nil,
          address: nil | Address.t() \\ nil,
          tags: nil | [Tag.t()] \\ nil
        )

        @spec to_json(t()) :: T.atom_json()
        def to_json(%__MODULE__{} = s) do
          ToJson.object!(
            name: ToJson.string(s.name),
            age: s.age,
            email: ToJson.string(s.email) |> ToJson.omit_nil(),
            address: ToJson.object(s.address) |> ToJson.or_nil(),
            tags: ToJson.array(s.tags, Tag) |> ToJson.omit_nil()
          )
        end
      end

  ### Bang vs non-bang

  Use the bang variants (`object!/1`, `string!/1`, etc.) when you
  are certain the values are valid at compile/construction time.
  Use the non-bang variants (`object/1`, `string/1`, etc.) in
  callbacks or mappers where runtime validation is needed.

  The non-bang variants return `ToJsonError` on failure. Pipe errors
  through `or_nil/1` or `omit_nil/1` to handle them gracefully.
  """

  alias Overspecific.Utils.Types, as: T

  use Overspecific.Utils.TypedStruct

  defmodule ToJsonError do
    @moduledoc "Error raised when a value cannot be converted to JSON."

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

    @spec invalid(T.json_types(), term()) :: t()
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

  @type possible_error(t) :: t | ToJsonError.t()
  @type mapper(t) :: (t -> possible_error(T.json())) | module()

  @doc """
  Coerces a value to a JSON boolean.

  Returns the boolean or a `ToJsonError` if the value is not a boolean.

  ## Examples

      iex> boolean(true)
      true

      iex> boolean(false)
      false

      iex> boolean("nope")
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: ~s(expected boolean, got "nope"), value: "nope"}

      iex> boolean(nil)
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "expected boolean, got nil", value: nil}

  """
  @spec boolean(term()) :: possible_error(T.json_boolean())
  def boolean(value) when is_boolean(value) do
    value
  end

  def boolean(value) do
    ToJsonError.invalid(:boolean, value)
  end

  @spec boolean!(term()) :: T.json_boolean()
  def boolean!(value) do
    value
    |> boolean()
    |> unwrap!()
  end

  @doc """
  Coerces a value to a JSON string.

  Returns the string or a `ToJsonError` if the value is not a string.

  ## Examples

      iex> string("hello")
      "hello"

      iex> string("")
      ""

      iex> string(:nope)
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "expected string, got :nope", value: :nope}

      iex> string(42)
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "expected string, got 42", value: 42}

      iex> string(nil)
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "expected string, got nil", value: nil}

  """
  @spec string(term()) :: possible_error(T.json_string())
  def string(value) when is_binary(value) do
    value
  end

  def string(value) do
    ToJsonError.invalid(:string, value)
  end

  @doc """
  Coerces a value to a JSON number.

  ## Examples

      iex> number(42)
      42

      iex> number(3.14)
      3.14

      iex> number("nope")
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: ~s(expected number, got "nope"), value: "nope"}

      iex> number(nil)
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "expected number, got nil", value: nil}

  """
  @spec number(term()) :: possible_error(T.json_number())
  def number(value) when is_number(value) do
    value
  end

  def number(value) do
    ToJsonError.invalid(:number, value)
  end

  @spec number!(term()) :: T.json_number()
  def number!(value) do
    value
    |> number()
    |> unwrap!()
  end

  @doc """
  Coerces a value to JSON null.

  ## Examples

      iex> null(nil)
      nil

      iex> null("nope")
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: ~s(expected null, got "nope"), value: "nope"}

  """
  @spec null(term()) :: possible_error(T.json_null())
  def null(nil) do
    nil
  end

  def null(value) do
    ToJsonError.invalid(:null, value)
  end

  @spec null!(term()) :: T.json_null()
  def null!(value) do
    value
    |> null()
    |> unwrap!()
  end

  @doc """
  Coerces a value to a JSON string, raising on failure.

  ## Examples

      iex> string!("hello")
      "hello"

      iex> string!(42)
      ** (Overspecific.Utils.ToJson.ToJsonError) expected string, got 42

  """
  @spec string!(term()) :: T.json_string()
  def string!(value) do
    value
    |> string()
    |> unwrap!()
  end

  @doc """
  Omits nil values by converting them to an absent error.

  Returns `%ToJsonError{code: :absent}` if the value is nil or if
  it is an `:invalid` error with a nil value.
  All other values (including errors) are passed through unchanged.

  Use with `array/2` or `object/1` to omit nil values from the output.

  ## Examples

      iex> omit_nil("hello")
      "hello"

      iex> omit_nil(nil)
      %Overspecific.Utils.ToJson.ToJsonError{code: :absent, message: "", value: nil}

      iex> omit_nil(Overspecific.Utils.ToJson.ToJsonError.invalid(:string, nil))
      %Overspecific.Utils.ToJson.ToJsonError{code: :absent, message: "", value: nil}

      iex> omit_nil(Overspecific.Utils.ToJson.ToJsonError.invalid(:string, 42))
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "expected string, got 42", value: 42}

  """
  @spec omit_nil(possible_error(T.json())) :: possible_error(T.json())
  def omit_nil(nil) do
    ToJsonError.absent()
  end

  def omit_nil(%ToJsonError{code: :invalid, value: nil}) do
    ToJsonError.absent()
  end

  def omit_nil(value) do
    value
  end

  @doc """
  Converts an `:invalid` error on nil into nil.

  Any other value (including other errors) is passed through unchanged.
  Use with `object/1` to make a field optional: if it is nil,
  it is treated as absent rather than an error.

  ## Examples

      iex> or_nil("hello")
      "hello"

      iex> or_nil(nil)
      nil

      iex> or_nil(Overspecific.Utils.ToJson.ToJsonError.invalid(:string, 42))
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "expected string, got 42", value: 42}

      iex> or_nil(Overspecific.Utils.ToJson.ToJsonError.invalid(:string, nil))
      nil

      iex> or_nil(Overspecific.Utils.ToJson.ToJsonError.absent())
      %Overspecific.Utils.ToJson.ToJsonError{code: :absent, message: "", value: nil}

  """
  @spec or_nil(possible_error(T.json())) :: possible_error(T.json())
  def or_nil(%ToJsonError{code: :invalid, value: nil}) do
    nil
  end

  def or_nil(value) do
    value
  end

  @doc """
  Recursively validates that a value is valid JSON.

  Returns the value if it is valid, or the first `ToJsonError` found
  during traversal. Errors are prefixed with context (array index or
  object key) as they propagate up.

  ## Examples

      iex> validate(nil)
      nil

      iex> validate(true)
      true

      iex> validate(42)
      42

      iex> validate("hello")
      "hello"

      iex> validate([1, "a", true])
      [1, "a", true]

      iex> validate(%{"name" => "Alice", "age" => 42})
      %{"name" => "Alice", "age" => 42}

      iex> validate(:nope)
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "expected null, got :nope", value: :nope}

      iex> validate([1, :bad, 3])
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "while building array, index 1: expected null, got :bad", value: :bad}

      iex> validate(%{"a" => 1, "b" => :bad})
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: ~s(while building object, key "b": expected null, got :bad), value: :bad}

      iex> validate(%{:atom_key => 1})
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "expected string, got :atom_key", value: :atom_key}

      iex> validate(%{"name" => "Alice", "age" => boolean(nil)})
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: ~s(while building object, key "age": expected boolean, got nil), value: nil}

      iex> validate(%{"name" => "Alice", "age" => or_nil(boolean(nil))})
      %{"name" => "Alice", "age" => nil}

  """
  @spec validate(term()) :: possible_error(T.json())
  def validate(value)

  def validate(value) when value in [nil, true, false] do
    value
  end

  def validate(value) when is_number(value) do
    value
  end

  def validate(value) when is_binary(value) do
    value
  end

  def validate(%ToJsonError{} = error) do
    error
  end

  def validate(list) when is_list(list) do
    result =
      list
      |> Enum.with_index()
      |> Enum.reduce_while([], fn {item, index}, acc ->
        case validate(item) do
          %ToJsonError{} = error ->
            {:halt, ToJsonError.prefix_message(error, "while building array, index #{index}")}

          valid ->
            {:cont, [valid | acc]}
        end
      end)

    case result do
      %ToJsonError{} = error -> error
      list -> Enum.reverse(list)
    end
  end

  def validate(map) when is_map(map) do
    result =
      Enum.reduce_while(map, %{}, fn {key, value}, acc ->
        if is_binary(key) do
          case validate(value) do
            %ToJsonError{} = error ->
              {:halt,
               ToJsonError.prefix_message(error, "while building object, key #{inspect(key)}")}

            valid ->
              {:cont, Map.put(acc, key, valid)}
          end
        else
          {:halt, ToJsonError.invalid(:string, key)}
        end
      end)

    case result do
      %ToJsonError{} = error -> error
      acc -> acc
    end
  end

  def validate(value) do
    ToJsonError.invalid(:null, value)
  end

  @doc """
  Same as `validate/1` but raises on error.

  ## Examples

      iex> validate!(nil)
      nil

      iex> validate!(%{"name" => "Alice"})
      %{"name" => "Alice"}

      iex> validate!(:nope)
      ** (Overspecific.Utils.ToJson.ToJsonError) expected null, got :nope

  """
  @spec validate!(term()) :: T.json()
  def validate!(value) do
    value
    |> validate()
    |> unwrap!()
  end

  @doc """
  Maps each element of a list through `mapper`, collecting results.

  If any element fails mapping (the mapper returns a `ToJsonError`
  with code `:invalid`), the first such error is returned.

  If the mapper returns a `ToJsonError` with code `:absent`, the
  element is omitted from the result and processing continues.

  Returns a `ToJsonError` if the input is not a list.

  ## Examples

      iex> array(["a", "b", "c"], &string/1)
      ["a", "b", "c"]

      iex> array([], fn _ -> %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "oops"} end)
      []

      iex> array(["a", 42, "c"], &string/1)
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "while building array, index 1: expected string, got 42", value: 42}

      iex> array(["a", 42, "c"], fn
      ...>   x when is_binary(x) -> x
      ...>   _ -> Overspecific.Utils.ToJson.ToJsonError.absent()
      ...> end)
      ["a", "c"]

  """
  @spec array(term(), mapper(term()) | module()) :: possible_error(list(T.json()))
  def array(list, mapper) when is_list(list) and is_atom(mapper) do
    array(list, fn
      %^mapper{} = value -> object(value)
      value -> ToJsonError.invalid(:null, value)
    end)
  end

  def array(list, mapper) when is_list(list) do
    result =
      list
      |> Enum.with_index()
      |> Enum.reduce_while([], fn {item, index}, acc ->
        case mapper.(item) do
          %ToJsonError{code: :absent} ->
            {:cont, acc}

          %ToJsonError{} = error ->
            {:halt, ToJsonError.prefix_message(error, "while building array, index #{index}")}

          mapped ->
            case validate(mapped) do
              %ToJsonError{} = error ->
                {:halt, ToJsonError.prefix_message(error, "while building array, index #{index}")}

              valid ->
                {:cont, [valid | acc]}
            end
        end
      end)

    case result do
      %ToJsonError{} = error -> error
      list -> Enum.reverse(list)
    end
  end

  def array(value, _mapper) do
    ToJsonError.invalid(:array, value)
  end

  @doc """
  Same as `array/2` but raises on error.

  ## Examples

      iex> array!(["a", "b", "c"], &string/1)
      ["a", "b", "c"]

      iex> array!(["a", 42, "c"], &string/1)
      ** (Overspecific.Utils.ToJson.ToJsonError) while building array, index 1: expected string, got 42

  """
  @spec array!(term(), mapper(term())) :: list(T.json())
  def array!(value, mapper) do
    value
    |> array(mapper)
    |> unwrap!()
  end

  @doc """
  Converts a map with atom keys into a JSON object with string keys.

  If any value is a `ToJsonError` with code `:invalid`, the first
  such error is returned.

  If a value is a `ToJsonError` with code `:absent`, the key is
  omitted from the result and processing continues.

  Returns a `ToJsonError` if the input is not a map.

  ## Examples

      iex> object(%{name: "Alice", age: 42})
      %{"name" => "Alice", "age" => 42}

      iex> object(%{ok: true, bad: string(nil)})
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: "while building object, key :bad: expected string, got nil"}

      iex> object(%{name: "Alice", bad: Overspecific.Utils.ToJson.ToJsonError.absent()})
      %{"name" => "Alice"}

      iex> object("not a map")
      %Overspecific.Utils.ToJson.ToJsonError{code: :invalid, message: ~s(expected object, got "not a map"), value: "not a map"}

  """
  @spec object(term()) :: possible_error(T.json_object() | T.atom_json_object())
  def object(%module{} = value) do
    module.to_json(value)
  end

  def object(kw) when is_list(kw) do
    kw
    |> Map.new()
    |> object()
  end

  def object(map) when is_map(map) do
    result =
      Enum.reduce_while(map, %{}, fn {key, value}, acc ->
        case value do
          %ToJsonError{code: :absent} ->
            {:cont, acc}

          %ToJsonError{} = error ->
            {:halt,
             ToJsonError.prefix_message(error, "while building object, key #{inspect(key)}")}

          _value ->
            case validate(value) do
              %ToJsonError{} = error ->
                {:halt,
                 ToJsonError.prefix_message(error, "while building object, key #{inspect(key)}")}

              valid ->
                {:cont, Map.put(acc, to_string(key), valid)}
            end
        end
      end)

    case result do
      %ToJsonError{} = error -> error
      acc -> acc
    end
  end

  def object(value) do
    ToJsonError.invalid(:object, value)
  end

  @doc """
  Same as `object/1` but raises on error.

  ## Examples

      iex> object!(%{name: "Alice", age: 42})
      %{"name" => "Alice", "age" => 42}

      iex> object!(%{ok: true, bad: string(nil)})
      ** (Overspecific.Utils.ToJson.ToJsonError) while building object, key :bad: expected string, got nil

  """
  @spec object!(term()) :: T.json_object() | T.atom_json_object()
  def object!(value) do
    value
    |> object()
    |> unwrap!()
  end

  @spec unwrap!(possible_error(T.json())) :: T.json()
  defp unwrap!(%ToJsonError{} = error) do
    raise error
  end

  defp unwrap!(value) do
    value
  end
end
