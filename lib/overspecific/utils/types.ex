defmodule Overspecific.Utils.Types do
  @moduledoc """
  Type aliases for use in specs.

  Provides short, consistent type names that wrap
  `Overspecific.Utils.Result` types so you don't need to write
  raw tuple types in your `@spec` annotations.
  """

  alias Overspecific.Utils.Result

  @type success :: Result.success()
  @type success(value) :: Result.success(value)
  @type error(reason) :: Result.error(reason)
  @type result :: Result.result()
  @type result(value) :: Result.result(value)
  @type result_e(reason) :: Result.result_e(reason)
  @type result_e(value, reason) :: Result.result_e(value, reason)

  @type map(k, v) :: %{optional(k) => v}
  @type atom_map(v) :: map(atom(), v)
  @type string_map(v) :: map(String.t(), v)

  @type json_types :: :null | :boolean | :number | :string | :array | :object

  @type json_null :: nil
  @type json_boolean :: boolean()
  @type json_number :: number()
  @type json_string :: String.t()
  @type json_primitive :: json_null | json_boolean | json_number | json_string
  @type json_array :: list(json())
  @type json_key :: json_string()
  @type json_object :: map(json_key(), json())
  @type json :: json_primitive | json_array | json_object

  @type atom_json_array :: list(atom_json())
  @type atom_json_key :: atom()
  @type atom_json_object :: map(atom_json_key(), atom_json())
  @type atom_json :: json_primitive | atom_json_array | atom_json_object

  @type lax_json_array :: list(lax_json())
  @type lax_json_key :: atom_json_key() | json_key()
  @type lax_json_object :: map(lax_json_key(), lax_json())
  @type lax_json :: json_primitive | lax_json_array | lax_json_object
end
