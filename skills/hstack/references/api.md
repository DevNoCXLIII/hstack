# Craft Lens: APIs & Backends

- **Consumer model:** Model caller domain, not internal storage tables.
- **Honest status & errors:** Standard status codes (never `200 OK` wrapping failure). Structured errors with stable code, clear message, and field hint — no stack traces, internals, or secrets.
- **Validation & invariants:** Check types, ranges, auth, and preconditions before mutating state.
- **Retries & concurrency:** Idempotency, atomic/transactional writes, bounded timeouts, safe partial-failure recovery; keep compatibility and emit correlated, secret-free error logs.

## Verify

- Hit a real running server/harness (not pure mocks): happy-path shape/headers/status; malformed/missing/boundary/unauthorized inputs leaving state unmutated; duplicate/retry (idempotency) + concurrent mutations; persisted state and error logs.
