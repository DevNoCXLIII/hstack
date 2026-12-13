---
name: hstack-verify
description: "Reality-first verification and Evidence Report for existing changes, PRs, or ticket #N. Runs project verifiers and live runtime/UI/CLI/API/library checks; never relies on compilation alone."
---

# `hstack-verify` — Reality-First Verification

Prove software works by executing and observing the real artifact, then emit an honest **Evidence Report**.

## 1. Gather Context & Scope

- Read `.hstack/config.yaml` if present; defaults when absent: `rigor: standard`, `surfaces: auto`, `tracker: github`, `post_evidence: prompt`. Apply any inline user overrides.
- Identify the verification target:
  - **Ticket `#N`:** Load `#N` (via `gh` or `.hstack/tickets/`) and extract its `Acceptance Contract`, `Edge States`, and `Verification Hint`.
  - **Working tree / PR / prompt:** Inspect `git diff` / changed files and conversation criteria to state concrete behaviors under test.
- Infer active `surfaces` when `auto`. If sibling craft lenses exist at [../hstack/references/](../hstack/references/), read **only** matching lens file(s) (`ui.md`, `cli.md`, `api.md`, `systems.md`).

## 2. Run Real Proof (Compilation Is Not Verification)

- **Project verifiers:** Execute every script or Markdown check spec configured in `verifiers`. If `verifiers` is omitted, inspect `.hstack/verifiers/` for runnable project checks, and log any argument-dependent or unconfigured template scripts under **Unverified / Gaps** instead of silently skipping them.
- **Live execution & tests:** Run automated tests **and** exercise the running artifact directly (boot/drive UI, invoke CLI binary, call HTTP endpoints, or stress public library boundaries/invariants).
- Scale edge coverage by `rigor`:
  - `fast`: test suite + happy-path live execution.
  - `standard`: full Contract outcomes + key edge states (empty, error, invalid inputs, concurrency/retries, overflow/narrow viewport where relevant).
  - `strict`: adversarial edge probing + repeated/failure-path checks + zero silent assumptions.
- Never fabricate results or extrapolate passing unit tests into live UI/runtime claims.

## 3. Emit Standardized Evidence Report

```markdown
### Evidence Report
- **Contract Results:**
  - `<criterion>` — **PASS** / **FAIL** (`<exact command, HTTP status/body, or observed runtime/UI behavior>`)
- **Edge States Checked:** `<list of non-happy paths actually exercised and their outcomes>`
- **Unverified / Gaps:** `<explicit list of anything that could not be executed or observed, e.g. no browser runner available; "None" only if everything was directly verified>`
```

- Honor `post_evidence`: if running against ticket `#N` on GitHub, ask before posting a comment when `prompt` (default), skip if `never`, or post only when `auto`.
