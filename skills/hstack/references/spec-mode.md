# `hstack` Mode B — Parent Spec Coordinator & Model Routing

Load for parent Specs (`hstack:spec`, `Type: spec`, or child tickets) or delegated `models.worker`/`models.critic` routing.

## Model Routing

- Walk configured list in order (inline overrides win). Use host quota check if exposed to pick the first entry with headroom.
- Resolve portable hints (`inherit`, `fast`, `strong`, `cross-provider`) or `<provider/model>` pins against enabled host models; single-provider hosts fall back from portable hints to `inherit` (log under **Unverified** when `rigor: strict`).
- On rate-limit/quota/capacity error, advance to the next **configured** entry and record the switch in **Results**. Never substitute an unlisted model silently; stop and ask if exhausted.

## Thin Coordinator (`#10`)

Never write ticket code in the parent context:

1. **In My Own Words** for Spec goal/contract + table of child tickets, `Blocked by`, and status (`ready` | `in-progress` | `done` | `blocked`).
2. `gate`: `align` confirms each ready frontier; `checkpoint` confirms each ticket + final handoff; `auto` runs the DAG unless blocked/drifted.
3. **Subagent hosts (flat 1-level):**
   - Sequential (`concurrency: 1`), or parallel (`concurrency > 1`) **only** with isolated worktrees (else fall back to `1` with note). Route Workers via `models.worker`, Critics/Evaluators via `models.critic`.
   - **Worker Brief:** Pass only `#N`, parent Spec summary, `.hstack/config.yaml` dials, and exact `references/*.md` path(s) (never assume inherited skills). Worker checks `#N` vs. `main`, runs **non-blocking** `Build → Verify`, returns compact summary + proof, or stops with `BLOCKED / DRIFT` (contradiction, spec drift, or missing blocker; parent pauses for user):
     - `fast`/`standard`: **scoped proof only** (`#N`'s Contract + fast tests for touched files; skip full `.hstack/verifiers/`, E2E, and per-ticket Critic).
     - `strict`: full Verify + fresh flat **Critic Subagent** per ticket (max **2 retries**).
   - After parallel batches, integrate clean merges + quick build/touched-test check; dispatch fix subagent (or escalate conflicts).
   - **Spec-End Evaluator:** Once all tickets land (or at a partial milestone), one fresh subagent (`models.critic`) gets Spec Contract, compact ticket summaries, verifiers, and lens path(s). Runs all `.hstack/verifiers/` + live E2E (reading diffs only where needed), skeptical Spec critique (skipped if `rigor: fast`), and emits one consolidated **Results** report. Findings → targeted Fix Worker + incremental re-verify of failed criteria + affected regressions (full re-verify if core plumbing changed); max **2 retries** before escalating to user.
4. **Single-agent hosts:** Run **one** selected ready ticket via Mode A, record status (`post_evidence` or local note), and prompt for a fresh session before the next ticket.
