defmodule ExUnitNDJSONFormatter do
  @moduledoc """
  An ExUnit formatter that emits NDJSON aimed at LLM consumption.

  Each failing test produces one JSON object per line. The suite finishes with
  a single stats line. No other output (no dot trail, no banners, no pending
  notices) is written.

  Select it with `mix test --formatter ExUnitNDJSONFormatter`.

  ExUnit formatters are `GenServer`s that receive events as casts; ExUnit's
  `ExUnit.Formatter` module documents the event protocol but is not declared
  as a behaviour, so this module does not declare `@behaviour ExUnit.Formatter`.

  ## Failure line

      {"type":"failure","module":"FooTest","name":"test does the thing","file":"test/foo_test.exs","line":12,"reason":"...","stacktrace":"...","left":1,"right":2}

  `left` and `right` appear only for equality-style `ExUnit.AssertionError`
  failures where ExUnit populated them; both are omitted otherwise. Values
  that the built-in `JSON` encoder cannot encode (tuples, arbitrary structs)
  are coerced to their `inspect/1` string.

  ## Stats line

      {"type":"stats","total":42,"failures":1,"skipped":0,"excluded":2,"passed":39,"run_time_seconds":0.082,"load_time_seconds":0.0015}
  """

  @no_value ExUnit.AssertionError.no_value()

  @type test :: %ExUnit.Test{}
  @type failure :: {atom(), term(), Exception.stacktrace()}
  @type times_us :: %{run: non_neg_integer(), load: non_neg_integer() | nil}
  @type state :: %{
          total: non_neg_integer(),
          failures: non_neg_integer(),
          skipped: non_neg_integer(),
          excluded: non_neg_integer(),
          passed: non_neg_integer()
        }

  @spec init(keyword()) :: {:ok, state()}
  def init(_opts) do
    {:ok, %{total: 0, failures: 0, skipped: 0, excluded: 0, passed: 0}}
  end

  @spec handle_cast(term(), state()) :: {:noreply, state()}
  def handle_cast({:suite_started, _opts}, state) do
    {:noreply, state}
  end

  def handle_cast({:suite_finished, times_us}, state) do
    emit_stats(state, times_us)
    {:noreply, state}
  end

  def handle_cast({:test_finished, %ExUnit.Test{state: nil}}, state) do
    {:noreply, %{state | passed: state.passed + 1, total: state.total + 1}}
  end

  def handle_cast({:test_finished, %ExUnit.Test{state: {:skipped, _reason}}}, state) do
    {:noreply, %{state | skipped: state.skipped + 1, total: state.total + 1}}
  end

  def handle_cast({:test_finished, %ExUnit.Test{state: {:excluded, _reason}}}, state) do
    {:noreply, %{state | excluded: state.excluded + 1, total: state.total + 1}}
  end

  def handle_cast({:test_finished, %ExUnit.Test{state: {:failed, failures}} = test}, state) do
    emit_failure(test, failures)
    {:noreply, %{state | failures: state.failures + 1, total: state.total + 1}}
  end

  def handle_cast(_event, state) do
    {:noreply, state}
  end

  @spec emit_failure(test(), [failure()]) :: :ok
  defp emit_failure(%ExUnit.Test{} = test, failures) do
    {kind, reason, stacktrace} = hd(failures)

    line = %{
      type: "failure",
      module: inspect(test.module),
      name: Atom.to_string(test.name),
      file: to_string(test.tags[:file]),
      line: test.tags[:line],
      reason: format_reason(kind, reason),
      stacktrace: Exception.format_stacktrace(stacktrace)
    }

    line =
      case extract_left_right(reason) do
        nil -> line
        {left, right} -> Map.merge(line, %{left: coerce(left), right: coerce(right)})
      end

    write_line(line)
  end

  @spec emit_stats(state(), times_us()) :: :ok
  defp emit_stats(state, times_us) do
    run_seconds = to_seconds(times_us[:run])
    load_seconds = to_seconds(times_us[:load])

    line = %{
      type: "stats",
      total: state.total,
      failures: state.failures,
      skipped: state.skipped,
      excluded: state.excluded,
      passed: state.passed,
      run_time_seconds: run_seconds,
      load_time_seconds: load_seconds
    }

    write_line(line)
  end

  @spec format_reason(atom(), term()) :: String.t()
  defp format_reason(kind, reason) do
    Exception.format_banner(kind, reason)
  end

  @spec extract_left_right(term()) :: {term(), term()} | nil
  defp extract_left_right(%ExUnit.AssertionError{left: left, right: right}) do
    if left == @no_value or right == @no_value do
      nil
    else
      {left, right}
    end
  end

  defp extract_left_right(_reason) do
    nil
  end

  @spec coerce(term()) :: term()
  defp coerce(value) do
    if encodable?(value) do
      value
    else
      inspect(value)
    end
  end

  @spec encodable?(term()) :: boolean()
  defp encodable?(value) when value in [nil, true, false] do
    true
  end

  defp encodable?(value) when is_number(value) do
    true
  end

  defp encodable?(value) when is_binary(value) do
    true
  end

  defp encodable?(value) when is_atom(value) do
    true
  end

  defp encodable?(value) when is_list(value) do
    Enum.all?(value, &encodable?/1)
  end

  defp encodable?(value) when is_map(value) do
    Enum.all?(value, fn {key, val} -> encodable?(key) and encodable?(val) end)
  end

  defp encodable?(_value) do
    false
  end

  @spec to_seconds(non_neg_integer() | nil) :: float()
  defp to_seconds(nil) do
    0.0
  end

  defp to_seconds(microseconds) do
    microseconds / 1_000_000
  end

  @spec write_line(map()) :: :ok
  defp write_line(line) do
    IO.binwrite([JSON.encode!(line), "\n"])
  end
end
