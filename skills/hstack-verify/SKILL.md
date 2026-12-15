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

- **Project verifiers:** Execute every script or Markdown check spec configured in `verifiers`. If `verifiers` is omitted, inspect `.hstack/verifiers/` for runnable project checks, and log any argument-dependent or unconfigured template scripts under **Unverified** instead of silently skipping them.
- **Live execution & tests:** Run automated tests **and** exercise the running artifact directly (boot/drive UI, invoke CLI binary, call HTTP endpoints, or stress public library boundaries/invariants).
- Scale edge coverage by `rigor`:
  - `fast`: test suite + happy-path live execution.
  - `standard`: full Contract outcomes + key edge states (empty, error, invalid inputs, concurrency/retries, overflow/narrow viewport where relevant).
  - `strict`: adversarial edge probing + repeated/failure-path checks + zero silent assumptions.
- Never fabricate results or extrapolate passing unit tests into live UI/runtime claims.

## 3. Evidence Report

**Results** — Lead with what was verified and the outcome. Use a short bullet per criterion or a table with columns for criterion, status, and evidence when easier to scan.

- Mark each executed check `PASS` or `FAIL` with the observed output, exit code, response, or UI state. Include edge cases and their outcomes.
- Mark skipped or blocked checks **Unverified** and explain why. Fold in any critique verdict, findings, fixes, and material trade-offs. Omit empty sections and duplicate summaries.
- For ticket comments, honor `post_evidence`. Ask first with `prompt` (default), skip with `never`, and post automatically with `auto`.
