# Craft Lens: Libraries & Core Systems (TigerStyle / clarity ethos)

Evaluate surface minimalism, explicit invariants, resource bounds, and failure modes.

## Craft Bar

- **Small, hard-to-misuse surface:** Expose the narrowest public API that cleanly solves the task; make invalid states unrepresentable via types or reject them at construction.
- **Explicit invariants & loud early failure:** Assert preconditions, postconditions, and internal invariants early so corrupt state fails immediately rather than drifting downstream.
- **Bounded & deterministic execution:** Enforce explicit limits on queues, buffers, retries, and timeouts; clean up resources deterministically on every exit path; avoid hidden global state and surprise allocations in hot paths.
- **Simple, explicit control flow:** Prefer shallow, readable logic over clever indirection or speculative abstractions; handle errors explicitly without broad catch-and-swallow blocks.
- **Behavior & invariant testing:** Tests prove public guarantees, edge values, state-machine transitions, concurrency races, and failure paths — never brittle mirrors of private implementation lines.

## Verification Protocol

- **Run real execution checks against public interfaces** (never claim correctness from typechecking alone):
  - Run the full relevant test suite plus targeted boundary tests (empty, zero, max-size, overflow, invalid input).
  - Test error/failure paths (timeouts, closed handles, partial writes, allocation/resource limits) to confirm clean cleanup and loud, accurate failure behavior.
  - Verify deterministic behavior across repeated runs and concurrent access where shared state exists.
  - Check public API signatures, exports, and docs/types match actual runtime behavior.
