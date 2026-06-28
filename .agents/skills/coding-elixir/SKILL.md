---
name: coding-elixir
description: Codebase conventions for Elixir code. MUST use when writing or reviewing Elixir code (`.ex`, `.exs`, `.heex`)
---

# Codebase rules for writing Elixir code

- `Req` is the HTTP library to use; no others will be added to the codebase
- The built-in `JSON` module should be used unless it is missing a feature that `Jason` provides, such as pretty-printing

## QC quick check command (`bin/qc`)

Compiles, formats, lints and runs tests.  Prefer this to running a compile step.

- `bin/qc` intelligently selects tests for recent changes
- `bin/qc --all` runs all tests
- `bin/qc test/thing_test.exs` runs a particular test

All arguments for `mix test` are passed through.

## Coding process (test-driven development)

1. Write tests for the changes being made
2. Run the QC step (`bin/qc`); expect the new tests to fail
3. Implement the changes
4. Run QC step (`bin/qc`); fix any errors and repeat until passing
5. Evaluate your changes against the rules in this file; if there are any issues go back to step 3

## Source files

- Name/path of the file should match the module inside
- Submodules _may_ be defined without a separate file, but only for smaller ones
- Submodules defined in the same file share some scope (not functions or types) -- so `alias`, `use` etc can and must be hoisted to the outer module

## Elixir

- Elixir constructs and types may be used before they are defined
- **Never** write `:ok`, `{:ok, value}`, or `{:error, reason}` tuples by hand, even in pattern matching. Use `Utils.Result` macros: `success()`, `success(value)`, and `error(reason)`.
- within a module, you can't refer to itself by name -- you must use `__MODULE__`. But generally you don't need to: function calls, types etc just work. `__MODULE__` is only used when you specifically need the module.
- **Never** do index-based list access (`mylist[i]`). Use `Enum.at/2`, pattern matching, or `List`.
- Block expressions (`if`, `case`, `cond`) must be rebound to a variable. Rebinding inside the block does nothing:

  ```elixir
  # INVALID
  if connected?(socket) do
    socket = assign(socket, :val, val)
  end

  # VALID
  socket =
    if connected?(socket) do
      assign(socket, :val, val)
    end
  ```

- **Never** use map access syntax (`changeset[:field]`) on structs. Use direct field access or `Ecto.Changeset.get_field/2`.
- Don't use `String.to_atom/1` on user input (memory leak risk).
- Predicate function names should not start with `is_` and should end with a question mark. Reserve `is_thing` for guards.
- OTP primitives (`DynamicSupervisor`, `Registry`) require names in the child spec, e.g. `{DynamicSupervisor, name: MyApp.MyDynamicSup}`.

## Style

- **Never** use single-line `def`, `if` etc (with `do:`) - just go for the multi-line version
- **Always** use `keyword_opts` (`use Utils`) to process keyword arguments:
  ```elixir
  [option_a: option_a, option_b: option_b] = keyword_opts(opts, [:option_b, option_a: nil])
  ```
  Must be destructured in alphabetical order; keywords without defaults will be required.

## Structs

- Prefer [typed structs](../../../lib/utils/typed_struct.ex) to `defstruct` or maps with fixed shapes
- Avoid `struct`, `struct!`: build structs using `%StructName{}`, modify with `%{existing | field: value}`
- Never use the `__struct__` internal field on structs
- Structs are maps under the hood; match structs before matching map

## Docs

- Modules must have a proper `@moduledoc` (no `false`, you must supply a real docstring)
  - Do not list out submodules in the module doc
- Public functions must have doc comments

## Types

- Dialyzer is used for type checking
- NEVER modify Dialyzer rules (such as ignoring) unless explicitly permitted by the user
- All functions must have `@spec`
- `@spec` goes before the function definition, not inside it
- Multi-head functions must only have one `@spec` for the whole group
- Multi-arity functions need a `@spec` per arity (this includes default parameters)
- NEVER write `:ok`, `{:ok, value}`, and `{:error, reason}` tuples in specs. Use `T.success()`, `T.success(value)`, and `T.error(reason)`.
- Don't use `map()`; use `T.map(k, v)`
- Avoid `any()`, `term()` because they don't actually specify anything
- Avoid `atom()` if a union of actual values would provide more information
- Avoid "hard map shapes" in `@spec`; generalise
- Use utility types in the [Types](../../../lib/overspecific/utils/types.ex) module when possible (alias it `as: T`)

## Mix

- Read docs before using tasks (`mix help task_name`).
- NEVER use `mix deps.clean --all`

## Testing

- Prefer doctests unless it would overwhelm the documentation
- **Always** use `start_supervised!/1` to start processes in tests.
- **Avoid** `Process.sleep/1` and `Process.alive?/1` in tests.
  - Wait for process termination with `Process.monitor/1` and assert on the DOWN message:

    ```elixir
    ref = Process.monitor(pid)
    assert_receive {:DOWN, ^ref, :process, ^pid, :normal}
    ```

  - Synchronize before the next call with `_ = :sys.get_state/1` instead of sleeping.

## Ecto

- **Always** preload associations in queries when they'll be accessed in templates.
- Remember `import Ecto.Query` and other supporting modules when you write `seeds.exs`.
- `Ecto.Schema` fields always use the `:string` type, even for `:text` columns.
- `Ecto.Changeset.validate_number/2` **does not** support `:allow_nil`. Ecto validations only run if a change for the given field exists and the value is not nil.
- You **must** use `Ecto.Changeset.get_field(changeset, :field)` to access changeset fields.
- Programmatic fields like `user_id` must not be listed in `cast` calls for security. Explicitly set them when creating the struct.
- **Always** invoke `mix ecto.gen.migration migration_name_using_underscores` when generating migrations.
