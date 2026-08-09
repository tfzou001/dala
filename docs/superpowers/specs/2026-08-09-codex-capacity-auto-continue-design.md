# Codex capacity auto-continue design

## Goal

When a running Codex CLI prints the exact capacity error
`Selected model is at capacity. Please try a different model.`, Dala sends
`continue` followed by Enter to that same terminal session automatically.

## Scope

- Trigger only when the foreground application is Codex.
- Match terminal output after ANSI control sequences have been removed, including
  matches split across adjacent output chunks.
- Send through the existing serialized terminal input queue.
- Send a `continue` for every complete capacity-error message observed, without
  requiring another user input first.
- Do not add settings or UI in this change.

## Design

`Dala.Terminal.Server` owns both the output stream and the serialized input queue,
so it will also own the detector. The server state keeps a small ANSI-filter state
and a suffix long enough to match across output boundaries.

Each emitted output chunk is filtered once for this detector. If the foreground
process classifies as `codex` and the combined suffix contains the exact error,
the server appends the bracketed-paste frames for `continue` plus Enter to its
input queue. The queue API is reused internally so this input cannot interleave
with user or MCP rich-input frames.

Every complete match triggers a new queued `continue`, including repeated
capacity responses caused by the automatic input. A new user input still clears
any partial match suffix so it cannot combine with stale output.

## Testing

Focused server tests cover an exact match, a chunk-boundary match, ANSI-decorated
output, disabled/non-Codex behavior, repeated capacity output, and the queued
Codex bracketed-paste framing.
