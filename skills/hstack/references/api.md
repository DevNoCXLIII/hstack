# Craft Lens: APIs & Backends (Stripe ethos)

Evaluate interface clarity, contract honesty, error recovery, and failure safety.

## Craft Bar

- **Consumer-centric modeling:** Endpoints, RPCs, schemas, and events reflect the caller's domain model rather than leaking raw database tables or internal storage quirks.
- **Predictable semantics & honest status:** Use standard HTTP/transport status codes and consistent response envelopes. Never return `200 OK` (or an empty success) while wrapping a failure.
- **Structured, actionable errors:** Error responses expose a stable machine code, clear human explanation, and field/parameter hint without leaking stack traces, internals, or secrets.
- **Boundary validation & invariants:** Validate types, ranges, auth/permissions, and state preconditions explicitly at entry before mutating state.
- **Safety under retries & concurrency:** Guard mutations with idempotency where applicable, atomic/transactional updates, bounded timeouts, and safe partial-failure recovery so duplicate or concurrent requests never corrupt state.
- **Backward compatibility & observability:** Preserve documented contracts; emit structured logs/diagnostics for failures with correlation context and zero credential leakage.

## Verification Protocol

- **Exercise a running server or integration harness** with real requests (not pure mock-everything unit tests):
  - Verify happy-path request/response shapes, headers, and status codes against the contract.
  - Send malformed payloads, missing fields, boundary values, and unauthorized requests to confirm clean validation errors and non-mutated state.
  - Test duplicate submissions / retries (idempotency) and concurrent updates where state mutations occur.
  - Inspect persisted state and error logs to confirm atomic changes and zero silent failures or secret leaks.
