defmodule Dala.Terminal.CodexCapacity do
  @moduledoc false

  alias Dala.Terminal.AnsiText

  @error "Selected model is at capacity. Please try a different model."
  @tail_bytes byte_size(@error) - 1

  defstruct enabled?: false,
            ansi_state: :text,
            tail: ""

  @doc "Creates a disabled detector for a terminal session."
  def new, do: %__MODULE__{}

  @doc "Enables or disables detection, clearing state when the mode changes."
  def set_enabled(%__MODULE__{enabled?: enabled?} = state, enabled?)
      when is_boolean(enabled?) do
    state
  end

  def set_enabled(%__MODULE__{} = state, enabled?) when is_boolean(enabled?) do
    %{reset(state) | enabled?: enabled?}
  end

  @doc "Clears a partial match before a new input sequence."
  def reset(%__MODULE__{} = state),
    do: %__MODULE__{state | ansi_state: :text, tail: ""}

  @doc "Observes one raw PTY output chunk and reports whether to send `continue`."
  def observe(%__MODULE__{enabled?: false} = state, _data), do: {state, false}

  def observe(%__MODULE__{} = state, data) when is_binary(data) do
    {plain, ansi_state} = AnsiText.filter(data, state.ansi_state)
    candidate = state.tail <> plain
    trigger? = :binary.match(candidate, @error) != :nomatch

    {%{
       state
       | ansi_state: ansi_state,
         tail: tail(candidate)
     }, trigger?}
  end

  @doc "The exact Codex message that activates the detector."
  def error_message, do: @error

  defp tail(data) when byte_size(data) <= @tail_bytes, do: data
  defp tail(data), do: binary_part(data, byte_size(data) - @tail_bytes, @tail_bytes)
end
