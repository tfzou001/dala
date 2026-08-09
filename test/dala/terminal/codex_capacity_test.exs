defmodule Dala.Terminal.CodexCapacityTest do
  use ExUnit.Case, async: true

  alias Dala.Terminal.CodexCapacity

  test "matches the exact message across output chunks" do
    state = CodexCapacity.new() |> CodexCapacity.set_enabled(true)
    message = CodexCapacity.error_message()

    {state, false} = CodexCapacity.observe(state, binary_part(message, 0, 18))
    {state, true} = CodexCapacity.observe(state, binary_part(message, 18, byte_size(message) - 18))
  end

  test "strips ANSI sequences before matching" do
    state = CodexCapacity.new() |> CodexCapacity.set_enabled(true)
    message = CodexCapacity.error_message()

    {state, true} = CodexCapacity.observe(state, "\e[31m" <> message <> "\e[0m")
  end

  test "does not trigger when disabled and triggers every time when enabled" do
    message = CodexCapacity.error_message()
    state = CodexCapacity.new()

    {state, false} = CodexCapacity.observe(state, message)
    state = CodexCapacity.set_enabled(state, true)
    {state, true} = CodexCapacity.observe(state, message)
    {_state, true} = CodexCapacity.observe(state, message)
  end
end
