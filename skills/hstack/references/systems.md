# Craft Lens: Libraries & Core Systems

- **Minimal surface:** Narrowest public API; make invalid states unrepresentable or reject at entry.
- **Explicit invariants:** Assert pre/postconditions early; fail loudly instead of drifting silently.
- **Bounded & deterministic:** Cap queues/buffers/retries/timeouts; deterministic cleanup on all exit paths; no hidden global state or surprise hot-path allocations.
- **Simple flow & tests:** Shallow, readable logic (no broad catch-and-swallow). Tests verify public guarantees, boundaries, state transitions, races, and failures — not private implementation mirrors.

## Verify

- Run against real public interfaces (never typecheck alone): relevant test suite + boundaries (empty, zero, max, overflow, invalid); error paths (timeouts, closed handles, partial writes, limits) checking cleanup; determinism + concurrency; exports/docs match runtime.
