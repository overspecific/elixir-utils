defmodule Overspecific.Utils.TypedStruct do
  @moduledoc """
  Macros for defining structs and exceptions with typed fields.

  Use `deftypedstruct` to define a struct where each field has a type.
  Use `deftypedexception` to define an exception with typed fields.
  Fields without a `\\\\` default are required and enforced via `@enforce_keys`.
  Fields with `\\\\` default are optional.

  ## Examples

      defmodule User do
        use Overspecific.Utils.TypedStruct

        deftypedstruct(
          name: String.t(),
          email: String.t(),
          age: integer() \\\\ 0,
          role: :member | :admin \\\\ :member
        )
      end

      defmodule MyError do
        use Overspecific.Utils.TypedStruct

        deftypedexception(
          message: String.t() \\\\ "",
          code: integer() \\\\ 0
        )
      end

  ## Notes

  - the default value _must_ match the type; e.g. nil default needs to be a nil-able field
  - for nil-able fields, put `nil` first in the type union
  - for exceptions, the `:message` field is special: Elixir auto-generates `message/1`
  """

  defmacro __using__(_opts) do
    quote do
      import Overspecific.Utils.TypedStruct, only: [deftypedstruct: 1, deftypedexception: 1]
    end
  end

  @doc """
  Defines a struct with typed fields.

  Each field is given as `name: type` or `name: type \\\\ default`.
  Fields without a default are required and enforced at compile time.
  """
  defmacro deftypedstruct(fields_ast) do
    {required_keys, struct_fields, type_entries} = parse_fields(fields_ast)

    caller_module = __CALLER__.module

    quote do
      @enforce_keys unquote(required_keys)
      defstruct unquote(struct_fields)
      @type t() :: %unquote(caller_module){unquote_splicing(type_entries)}
    end
  end

  @doc """
  Defines an exception with typed fields.

  Each field must be given as `name: type \\\\ default`. All fields require
  a default value because exceptions cannot enforce required keys.

  The `:message` field is special: Elixir auto-generates `message/1` for it.
  """
  defmacro deftypedexception(fields_ast) do
    {required_keys, struct_fields, type_entries} = parse_fields(fields_ast)

    if required_keys != [] do
      keys_str = Enum.map_join(required_keys, ", ", &inspect/1)

      raise CompileError,
        file: __CALLER__.file,
        line: __CALLER__.line,
        description:
          "deftypedexception fields must have defaults (missing: #{keys_str}). " <>
            "Exceptions cannot enforce required keys."
    end

    caller_module = __CALLER__.module

    quote do
      defexception unquote(struct_fields)
      @type t() :: %unquote(caller_module){unquote_splicing(type_entries)}
    end
  end

  defp parse_fields(fields_ast) do
    Enum.reduce(fields_ast, {[], [], []}, fn {key, value_ast}, {required, struct_fields, types} ->
      case value_ast do
        {:\\, _meta, [type_ast, default_ast]} ->
          {required, [{key, default_ast} | struct_fields], [{key, type_ast} | types]}

        type_ast ->
          {[key | required], [key | struct_fields], [{key, type_ast} | types]}
      end
    end)
    |> then(fn {r, sf, t} ->
      {Enum.reverse(r), Enum.reverse(sf), Enum.reverse(t)}
    end)
  end
end
