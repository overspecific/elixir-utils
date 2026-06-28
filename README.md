# Overspecific.Utils

Shared Elixir utilitie. The namespace is `Overspecific.Utils`

## What is in here

- `Overspecific.Utils` -- `keyword_opts/2` and `ternary/3` helpers, brought
  into scope with `use Overspecific.Utils`.
- `Overspecific.Utils.Result` -- `success/0`, `success/1`, `error/1`,
  `check/2` and `map_while/2` for working with `{:ok, _}` / `{:error, _}`
  tuples without writing them by hand.
- `Overspecific.Utils.TypedStruct` -- `deftypedstruct` and
  `deftypedexception` macros for structs and exceptions with typed fields
  and enforced required keys.
- `Overspecific.Utils.FromJson` -- helpers for building structs from JSON
  maps with per-field validation.
- `Overspecific.Utils.ToJson` -- helpers for converting structs to
  JSON-safe maps, with bang and non-bang variants.
- `Overspecific.Utils.StringUtils` -- small string helpers such as
  `present?/1`.
- `Overspecific.Utils.Types` -- short type aliases (`T.success()`,
  `T.result(value)`, `T.json()`, etc.) for use in `@spec` annotations.
  Consumers alias it `as: T`.
- `ExUnitNDJSONFormatter` -- an ExUnit formatter that emits one NDJSON
  line per failing test plus a final stats line, aimed at LLM consumption.
  Select it with `mix test --formatter ExUnitNDJSONFormatter`.

## Development

`bin/qc` runs the full preflight (compile, deps unlock, format, credo,
assay/dialyzer) and then the test suite. It is the usual entry point for
checking work before committing.

- `bin/qc` -- preflight then run failed and stale tests
- `bin/qc --all` -- preflight then run the whole suite
- `bin/qc test/foo_test.exs` -- preflight then run a specific file
- `mix preflight` -- just the preflight steps
- `mix precommit` -- preflight plus the full test suite

## Installation

If [available in Hex](https://hex.pm/docs/publish), the package can be
installed by adding `overspecific_utils` to your list of dependencies in
`mix.exs`:

```elixir
def deps do
  [
    {:overspecific_utils, "~> 0.1.0"}
  ]
end
```

Documentation can be generated with [ExDoc](https://github.com/elixir-lang/ex_doc)
and published on [HexDocs](https://hexdocs.pm). Once published, the docs
can be found at <https://hexdocs.pm/overspecific_utils>.
