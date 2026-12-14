---
name: hstack
description: End-to-end high-trust Align -> Build -> Verify -> Critique loop for all software. Works on freeform prompts, single GitHub ticket issues (#N), or multi-ticket parent Specs (orchestrated via fresh subagents per ticket).
---

# `hstack` — High-Trust Software Loop

Constrain **alignment, craft, and runtime proof**; leave implementation paths free.

## 1. Load Controls & Fast-Path Check

- Read `.hstack/config.yaml` if present. Defaults when omitted:
  - `gate: align` (`align` | `checkpoint` | `auto`)
  - `rigor: standard` (`fast` | `standard` | `strict`)
  - `surfaces: auto` (`auto` or subset of `[ui, cli, api, library, systems]`)
  - `concurrency: 1` (`1` = sequential; `> 1` = parallel frontier only with isolated worktrees)
  - `tracker: github` (`github` | `local`)
  - `post_evidence: prompt` (`never` | `prompt` | `auto`)
  - `models: { worker: [inherit, fast], critic: [cross-provider, inherit] }` *(single value or ordered fallback list: `inherit` | `fast` | `strong` | `cross-provider` | `<provider/model>`)*
  - `verifiers: []`
- Apply any explicit inline user overrides (e.g., `gate=auto`, `rigor=strict`).
- **Trivial Fast-Path:** For tiny, unambiguous, single-concern edits (typo/copy fix, obvious 1-file bug with clear repro) that do not alter UI/UX, public APIs, schemas, or come from a ticket/Spec, skip the `Align` pause and heavy ceremony: apply, run targeted verification, and report briefly.

## 2. Select Execution Mode

- **Ticket or Spec (`#N`):** Fetch issue `#N` via `gh issue view N --json number,title,body,labels,state,assignees,comments` (or read `.hstack/tickets/` when `tracker: local` or `gh` is unavailable: `spec-<slug>.md` with `Type: spec`, or `<NNN>-<slug>.md` matching `#N`).
  - If `#N` is a parent Spec (`hstack:spec`, `Type: spec`, or lists child tickets), run **Mode B (Parent Spec)**.
  - Otherwise run **Mode A** on ticket `#N`.
- **Freeform Prompt:** Run **Mode A**.

## 3. Mode A — Single Prompt or Ticket (`#N`)

### Pre-flight (Tickets Only)
- **Claiming check:** Inspect assignees, linked open PRs (`gh pr list --search "#N"`), and recent comments (ignoring stale comments when no assignee or open PR exists). Warn and pause if another teammate appears active on `#N`.
- **Dependencies & parent:** Read linked `Parent Spec` (if any) and check `Blocked by` issues; warn and pause if open blockers exist unless the user explicitly overrides.

### Phase 1: Align
- Output concise **In My Own Words** (`Goal`, `Assumptions & Non-Goals` — never parrot the prompt verbatim; add `Open Questions` only if material) plus an **Acceptance Contract** (for existing tickets, adopt the ticket's Acceptance Contract and flag any drift against current `main`).
- Pause for confirmation if `gate` is `align` or `checkpoint` (unless this exact ticket/contract was already explicitly approved in the current turn).

### Phase 2: Build
- Choose the cleanest implementation path freely.
- **Git & remote boundary:** Never push branches, open PRs, comment on issues, or close issues without explicit user approval (or `post_evidence: auto` for evidence comments). Keep local commits clean (one branch per ticket or one atomic commit per ticket).

### Phase 3: Verify
- Load **only** matching craft lens(es) from [references/ui.md](references/ui.md), [references/cli.md](references/cli.md), [references/api.md](references/api.md), and [references/systems.md](references/systems.md).
- Run every command/spec listed in `.hstack/config.yaml` `verifiers` (and `.hstack/verifiers/` if present).
- Exercise the **real running software** (tests + live UI, CLI binary, HTTP endpoints, or library bounds), covering edge states scaled by `rigor`:
  - `fast`: automated checks + happy-path live smoke proof.
  - `standard`: full Contract + key edge states (empty, error, invalid input, overflow/narrow viewport where applicable).
  - `strict`: adversarial edge probing + zero silent unverified claims.
- Compilation or static typechecking alone is never sufficient proof.

### Phase 4: Critique & Evidence Report
- Review changes and observed runtime behavior skeptically against the Contract, active lens(es), and anti-slop bar (no false-done, speculative bloat, swallowed errors, generic template UI, or dark patterns).
- When the host supports subagents and `rigor` is `standard` or `strict`, delegate Critique to a **separate fresh subagent** (passing the Contract, changed files/diff, runtime observations, and exact lens path(s)) routed via `models.critic` (per the Mode B routing rule below); otherwise perform an explicit adversarial self-audit. Fix blockers and re-verify.
- If `gate: checkpoint`, pause before final handoff.
- Emit the standardized **Evidence Report**:
  - **Contract Results:** `PASS` / `FAIL` per criterion with exact observed output/state.
  - **Edge States Checked:** non-happy paths exercised.
  - **Critic Notes:** issues caught/fixed or intentional trade-offs.
  - **Unverified / Gaps:** honest disclosure of anything not executed (e.g., no browser automation available).
- Respect `post_evidence` (`never` | `prompt` | `auto`) before posting the Evidence Report to GitHub.

## 4. Mode B — Parent Spec (`#10`) Thin Coordinator

Never implement ticket code directly in the parent context; preserve context for coordination:

1. Build the child ticket dependency graph (`Blocked by`) and present the frontier (`ready` / `in-progress` / `done` / `blocked`).
2. Respect `gate`: `align` confirms each ready frontier before dispatch; `checkpoint` confirms each ticket and before final handoff; `auto` runs the DAG unless blocked or drifted.
3. **If host supports subagents (flat 1-level delegation):**
   - Dispatch ready ticket(s) sequentially (`concurrency: 1`), or in parallel (`concurrency > 1`) **only** when the host provides isolated worktrees per worker (otherwise fall back to `concurrency: 1` with a brief note).
   - **Model routing (`models.worker` / `models.critic`):** Walk each configured list in order (inline overrides win). If the host exposes a sanctioned quota/usage check, pick the first eligible entry with headroom. Resolve portable hints (`inherit`, `fast`, `strong`, `cross-provider`) against enabled host models, falling back cleanly to `inherit` on single-provider hosts (log under **Unverified / Gaps** when `rigor: strict`). On rate-limit, quota, or capacity errors, advance to the next **configured** entry and record the switch in the Evidence Report. Never substitute an unlisted model silently — if every configured entry is unavailable or exhausted, stop and ask the user.
   - **Explicit Worker Brief:** Give each fresh **Worker Subagent** only ticket `#N`, parent Spec summary, active `.hstack/config.yaml` dials, and exact paths to relevant `references/*.md` lens file(s) (never assume inherited skills). Instruct the Worker to check `#N` against current `main` and run **non-blocking** `Build → Verify` scaled by `rigor`, returning a compact change summary + proof — stopping with `BLOCKED / DRIFT` only if it hits material contradiction, spec drift, or a missing blocker:
     - `fast` / `standard` *(default)*: **scoped proof only** — verify `#N`'s own Acceptance Contract plus fast tests covering touched files/modules; skip heavy repo-wide `.hstack/verifiers/`, full E2E sweeps, and per-ticket Critic.
     - `strict`: full ticket Verify + a separate fresh **Critic Subagent** flat from the parent per ticket (capped at **2 retries** per ticket).
   - On `BLOCKED / DRIFT`, pause and surface it to the user rather than guessing.
   - After parallel batches (`concurrency > 1`), integrate clean merges and run a quick post-merge build/touched-test check before unlocking the next frontier; dispatch a fix subagent (or escalate conflicts) rather than editing ticket code directly.
   - **Spec-End Final Gate (Fresh Evaluator Subagent):** Once all tickets land (or if the user stops at a partial milestone), dispatch **one fresh Evaluator Subagent** routed via `models.critic` with the Spec Acceptance Contract, compact per-ticket summaries, active verifiers, and exact lens path(s). It runs all `.hstack/verifiers/` and live end-to-end checks (inspecting specific file diffs only where behavior or invariants warrant it), performs skeptical Spec-wide critique (skipped under `rigor: fast`), and emits the consolidated **Spec Evidence Report**. On findings, dispatch a targeted Fix Worker and **incrementally re-verify** only failed criteria + affected regressions (unless core plumbing changed), capped at **2 retries** before escalating to the user.
4. **If host is single-agent (no subagents):** Execute **one** user-selected ready ticket via Mode A, record completion (via `post_evidence` or local ticket status note), then prompt the user to start a fresh session before picking up the next ticket.
