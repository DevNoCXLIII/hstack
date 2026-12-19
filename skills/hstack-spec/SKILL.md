---
name: hstack-spec
description: Draft approval-gated GitHub or local Spec and vertical-slice Tickets with dependencies for hstack.
---

# `hstack-spec` — Specs & Vertical-Slice Tickets

1. **Tracker:** Read `.hstack/config.yaml` (`tracker`, `surfaces`, `gate`). Default `github` via `gh` (`hstack:spec`, `hstack:ticket`); fall back to `.hstack/tickets/` (`spec-<slug>.md` `Type: spec`, `<NNN>-<slug>.md`) if `local` or `gh` unavailable.
2. **Explore first:** Inspect code/modules/tests/conventions; never ask facts readable in the repo.
3. **Decide:** Ask concisely **only** for unresolved product/UX/scope/architecture choices affecting design or slicing.
4. **Slice vertically (tracer bullets, never layers):** Reject *"DB" / "API" / "UI"* tickets. Each ticket cuts end-to-end as one demoable, cold-start behavior fitting a single fresh session:
   - **Spec (`hstack:spec`):** Goal & Problem; Resolved Decisions & Non-Goals; Shared Seams & Constraints; ordered child tickets + deps.
   - **Ticket (`hstack:ticket`):** `Parent Spec: #<spec>`, `Blocked by: #<dep>|none`, `In Plain Words`, `Acceptance Contract` (2–6 observable outcomes), `Edge States & Surfaces`, `Verification Hint`.
5. **Approval gate:** Emit **In My Own Words** + draft Spec summary, target tracker, and ticket/dependency table. **Stop** before `gh issue create/edit` or writing files.
6. **Publish:** (a) Create Parent Spec first with placeholder list; (b) create tickets in dep order referencing `#<spec>` and real `Blocked by`; (c) update Spec with child `#N` links and apply labels gracefully. Close with **Results** linking created issues/files, ready vs. blocked, and gaps (skip draft recap).
