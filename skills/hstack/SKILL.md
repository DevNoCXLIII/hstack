---
name: hstack
description: Create/update/delete repo changes (incl. docs, tiny fixes), tickets (#N), or Specs via Align, Build, Verify, and Critique. Read-only inquiries answered directly.
---

# `hstack` — High-Trust Software Loop

- **Inquiry** (info only, even `#N`): read-only, **Answer** (file/symbol/output + uncertainty), stop.
- **Change** (any edit): run loop below (explain+edit runs once). **Standalone skill**: honor its scope. Clarify if ambiguous.
- **Replies** (concise, omit empty fields, bullets/tables): **In My Own Words** (goal, rationale, assumptions/exclusions, open decisions; builds add **Acceptance Contract**: observable outcomes, edge cases, surfaces), **Answer**, **Results**, **Findings** (verdict + impact-ordered defects/fixes or scope/gaps).

## 1. Controls & Fast Path

Read `.hstack/config.yaml` + inline overrides (`gate=auto`, `rigor=strict`). Defaults: `gate: align` (`align`|`checkpoint`|`auto`), `rigor: standard` (`fast`|`standard`|`strict`), `surfaces: auto` (`[ui, cli, api, library, systems]`), `concurrency: 1`, `tracker: github` (`github`|`local`), `post_evidence: prompt` (`never`|`prompt`|`auto`), `models: { worker: [inherit, fast], critic: [cross-provider, inherit] }`, `verifiers: []`.

**Fast path:** Tiny unambiguous edits (e.g., typo) skip Align and Critique; edit, run targeted check, emit brief **Results** + proof + gaps, and stop here. Full loop for tickets, Specs, cross-component edits, or behavior/UI/API/schema/state changes.

## 2. Mode

- **`#N`:** Load via `gh issue view N --json number,title,body,labels,state,assignees,comments` (or `.hstack/tickets/`: `spec-<slug>.md` `Type: spec`, or `<NNN>-<slug>.md`).
  - **Parent Spec** (`hstack:spec`, `Type: spec`, or child list): read [references/spec-mode.md](references/spec-mode.md) (Mode B; never code tickets in parent context).
- **Freeform / single ticket:** Mode A below.

## 3. Mode A

- **Pre-flight (tickets):** Check assignees, open PRs (`gh pr list --search "#N"`), recent comments (ignore stale without assignee/PR); pause if claimed. Check `Parent Spec` + `Blocked by`; pause on open blockers unless overridden.
- **Align:** **In My Own Words** + **Acceptance Contract** (tickets: flag drift vs. `main`). Pause for `gate: align|checkpoint` unless already approved this turn.
- **Build:** Pick the cleanest path. No push, PR, or issue mutation without approval (`post_evidence: auto` = evidence comments only). One branch or atomic commit per ticket.
- **Verify:** Load **only** matching lens(es) ([ui.md](references/ui.md), [cli.md](references/cli.md), [api.md](references/api.md), [systems.md](references/systems.md)). Run `verifiers` (and `.hstack/verifiers/`). Execute the real artifact (never compile/typecheck alone): `fast` (tests + happy smoke), `standard` (Contract + empty/error/invalid/narrow edges), `strict` (adversarial + zero silent gaps).
- **Critique & Report:** Audit skeptically against Contract, lens(es), and anti-slop (no false-done, bloat, swallowed errors, template UI, or dark patterns). For `standard`/`strict` with subagents, delegate to a fresh subagent (pass Contract, diff, runtime proof, and lens path(s)) routed via `models.critic` per [references/spec-mode.md](references/spec-mode.md); else self-audit. Fix blockers, re-verify; pause if `gate: checkpoint`. Emit one **Results** report: `PASS`/`FAIL` + observed output/edge proof, findings/fixes, **Unverified** gaps + why (never imply skipped passed). Honor `post_evidence`.
