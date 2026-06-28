defmodule ExUnitNDJSONFormatterTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureIO

  alias ExUnit.AssertionError

  describe "passing tests" do
    test "emits only the stats line" do
      output =
        capture_io(fn ->
          {:ok, state0} = ExUnitNDJSONFormatter.init([])
          {:noreply, state1} = ExUnitNDJSONFormatter.handle_cast(passing_test_event(), state0)
          {:noreply, _state} = ExUnitNDJSONFormatter.handle_cast(suite_finished_event(), state1)
        end)

      [line] = String.split(output, "\n", trim: true)

      stats = JSON.decode!(line)

      assert stats["type"] == "stats"
      assert stats["total"] == 1
      assert stats["passed"] == 1
      assert stats["failures"] == 0
      assert stats["skipped"] == 0
      assert stats["excluded"] == 0
      assert stats["run_time_seconds"] == 0.082
      assert stats["load_time_seconds"] == 0.0015
    end
  end

  describe "failed tests" do
    test "emits a failure line then the stats line" do
      output =
        capture_io(fn ->
          {:ok, state0} = ExUnitNDJSONFormatter.init([])
          {:noreply, state1} = ExUnitNDJSONFormatter.handle_cast(failed_test_event(), state0)
          {:noreply, _state} = ExUnitNDJSONFormatter.handle_cast(suite_finished_event(), state1)
        end)

      [failure_line, stats_line] = String.split(output, "\n", trim: true)

      failure = JSON.decode!(failure_line)

      assert failure["type"] == "failure"
      assert failure["module"] == "FooTest"
      assert failure["name"] == "test fails"
      assert failure["file"] == "test/foo_test.exs"
      assert failure["line"] == 5
      assert failure["reason"] =~ "RuntimeError"
      assert failure["reason"] =~ "oops"

      stats = JSON.decode!(stats_line)
      assert stats["type"] == "stats"
      assert stats["total"] == 1
      assert stats["failures"] == 1
      assert stats["passed"] == 0
    end

    test "includes left and right for equality assertion failures" do
      output =
        capture_io(fn ->
          {:ok, state0} = ExUnitNDJSONFormatter.init([])
          {:noreply, state1} = ExUnitNDJSONFormatter.handle_cast(equality_failure_event(), state0)
          {:noreply, _state} = ExUnitNDJSONFormatter.handle_cast(suite_finished_event(), state1)
        end)

      [failure_line | _rest] = String.split(output, "\n", trim: true)

      failure = JSON.decode!(failure_line)

      assert failure["left"] == 1
      assert failure["right"] == 2
    end

    test "omits left and right when not populated on the assertion error" do
      output =
        capture_io(fn ->
          {:ok, state0} = ExUnitNDJSONFormatter.init([])

          {:noreply, state1} =
            ExUnitNDJSONFormatter.handle_cast(raise_failure_event(), state0)

          {:noreply, _state} = ExUnitNDJSONFormatter.handle_cast(suite_finished_event(), state1)
        end)

      [failure_line | _rest] = String.split(output, "\n", trim: true)

      failure = JSON.decode!(failure_line)

      refute Map.has_key?(failure, "left")
      refute Map.has_key?(failure, "right")
    end

    test "coerces non-encodable left values to an inspected string" do
      output =
        capture_io(fn ->
          {:ok, state0} = ExUnitNDJSONFormatter.init([])

          {:noreply, state1} =
            ExUnitNDJSONFormatter.handle_cast(tuple_equality_failure_event(), state0)

          {:noreply, _state} = ExUnitNDJSONFormatter.handle_cast(suite_finished_event(), state1)
        end)

      [failure_line | _rest] = String.split(output, "\n", trim: true)

      failure = JSON.decode!(failure_line)

      assert failure["left"] == "{1, 2}"
      assert failure["right"] == "{1, 3}"
    end
  end

  describe "skipped and excluded tests" do
    test "counts them in the stats line without emitting failure lines" do
      output =
        capture_io(fn ->
          {:ok, state0} = ExUnitNDJSONFormatter.init([])

          {:noreply, state1} = ExUnitNDJSONFormatter.handle_cast(skipped_test_event(), state0)
          {:noreply, state2} = ExUnitNDJSONFormatter.handle_cast(excluded_test_event(), state1)
          {:noreply, state3} = ExUnitNDJSONFormatter.handle_cast(passing_test_event(), state2)
          {:noreply, _state} = ExUnitNDJSONFormatter.handle_cast(suite_finished_event(), state3)
        end)

      [line] = String.split(output, "\n", trim: true)

      stats = JSON.decode!(line)

      assert stats["type"] == "stats"
      assert stats["total"] == 3
      assert stats["skipped"] == 1
      assert stats["excluded"] == 1
      assert stats["passed"] == 1
      assert stats["failures"] == 0
    end
  end

  describe "unknown events" do
    test "are ignored without affecting state" do
      output =
        capture_io(fn ->
          {:ok, state0} = ExUnitNDJSONFormatter.init([])
          {:noreply, state1} = ExUnitNDJSONFormatter.handle_cast({:module_started, nil}, state0)
          {:noreply, state2} = ExUnitNDJSONFormatter.handle_cast({:test_started, nil}, state1)
          {:noreply, state3} = ExUnitNDJSONFormatter.handle_cast(:max_failures_reached, state2)
          {:noreply, _state} = ExUnitNDJSONFormatter.handle_cast(suite_finished_event(), state3)
        end)

      [line] = String.split(output, "\n", trim: true)

      stats = JSON.decode!(line)

      assert stats["total"] == 0
      assert stats["passed"] == 0
    end
  end

  defp passing_test_event do
    {:test_finished,
     %ExUnit.Test{
       name: :"test passes",
       description: "test passes",
       module: FooTest,
       case: FooTest,
       state: nil,
       time: 1000,
       tags: %{file: "test/foo_test.exs", line: 1}
     }}
  end

  defp failed_test_event do
    {:test_finished,
     %ExUnit.Test{
       name: :"test fails",
       description: "test fails",
       module: FooTest,
       case: FooTest,
       state: {:failed, [{:error, %RuntimeError{message: "oops"}, []}]},
       time: 500,
       tags: %{file: "test/foo_test.exs", line: 5}
     }}
  end

  defp raise_failure_event do
    {:test_finished,
     %ExUnit.Test{
       name: :"test raises",
       description: "test raises",
       module: FooTest,
       case: FooTest,
       state: {:failed, [{:error, %RuntimeError{message: "boom"}, []}]},
       time: 500,
       tags: %{file: "test/foo_test.exs", line: 10}
     }}
  end

  defp equality_failure_event do
    error = %AssertionError{
      left: 1,
      right: 2,
      message: "Assertion with == failed",
      context: :==,
      expr: {:==, [], [1, 2]}
    }

    {:test_finished,
     %ExUnit.Test{
       name: :"test equals",
       description: "test equals",
       module: FooTest,
       case: FooTest,
       state: {:failed, [{:error, error, []}]},
       time: 500,
       tags: %{file: "test/foo_test.exs", line: 15}
     }}
  end

  defp tuple_equality_failure_event do
    error = %AssertionError{
      left: {1, 2},
      right: {1, 3},
      message: "Assertion with == failed",
      context: :==,
      expr: {:==, [], [{1, 2}, {1, 3}]}
    }

    {:test_finished,
     %ExUnit.Test{
       name: :"test tuple equals",
       description: "test tuple equals",
       module: FooTest,
       case: FooTest,
       state: {:failed, [{:error, error, []}]},
       time: 500,
       tags: %{file: "test/foo_test.exs", line: 20}
     }}
  end

  defp skipped_test_event do
    {:test_finished,
     %ExUnit.Test{
       name: :"test skipped",
       description: "test skipped",
       module: FooTest,
       case: FooTest,
       state: {:skipped, "not relevant"},
       time: 0,
       tags: %{file: "test/foo_test.exs", line: 25}
     }}
  end

  defp excluded_test_event do
    {:test_finished,
     %ExUnit.Test{
       name: :"test excluded",
       description: "test excluded",
       module: FooTest,
       case: FooTest,
       state: {:excluded, "skip"},
       time: 0,
       tags: %{file: "test/foo_test.exs", line: 30}
     }}
  end

  defp suite_finished_event do
    {:suite_finished, %{run: 82_000, load: 1_500}}
  end
end
