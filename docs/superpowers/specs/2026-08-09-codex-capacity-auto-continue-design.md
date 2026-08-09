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
- Send one `continue` for the first capacity-error display without requiring
  another user input first.
- Enforce a three-second minimum interval between automatic sends. If another
  capacity error is observed during that interval, keep one delayed send for
  the interval boundary and coalesce all further duplicates into it.
- Do not add settings or UI in this change.

## Design

`Dala.Terminal.Server` owns both the output stream and the serialized input queue,
so it will also own the detector. The server state keeps a small ANSI-filter state
and a suffix long enough to match across output boundaries.

Each emitted output chunk is filtered once for this detector. If the foreground
process classifies as `codex` and the combined suffix contains the exact error,
the server treats it as a capacity-error display. The first display appends the
bracketed-paste frames for `continue` plus Enter to its input queue. The queue
API is reused internally so this input cannot interleave with user or MCP
rich-input frames.

The server records the monotonic time of each automatic send. A later display
before three seconds have elapsed does not enqueue immediately; it arms one
delayed automatic job for the interval boundary. Further raw matches while
that job is pending are ignored. Once the delayed job is sent, the interval
starts again, so TUI redraws can never turn into a burst of queued `continue`
inputs. A new user input still clears any partial match suffix so it cannot
combine with stale output.

## Testing

Focused detector and server tests cover an exact match, a chunk-boundary match,
ANSI-decorated output, disabled/non-Codex behavior, immediate first-send
queueing, a delayed single pending send after the three-second interval, and
duplicate coalescing with the queued Codex bracketed-paste framing.
