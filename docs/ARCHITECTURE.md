# `hstack` Architecture

`hstack` turns the [Philosophy](PHILOSOPHY.md) into a lightweight, agent-agnostic verification and craft loop. It works across any coding agent that understands `AGENTS.md`, open Agent Skills (`SKILL.md`), or plain shell commands — while keeping **the user firmly in control** of gates, rigor, and scope.

---

## 1. Design Goals & Non-Goals

### Goals
- **Agent-agnostic by construction:** Built purely on open Markdown standards (`AGENTS.md`, `agentskills.io` `SKILL.md`) and ordinary shell/CLI scripts — runnable in Claude Code, Codex, Cursor, Antigravity, OpenCode, Gemini CLI, and future agents without proprietary adapters.
- **Minimal steering overhead:** Keep instruction footprint tiny. Constrain the *acceptance bar* and *evidence requirement*; never micromanage how a frontier model reasons or edits code.
- **Real user control:** Give humans simple, explicit dials (`gate`, `rigor`, `surfaces`, project-local verifiers) plus standalone skills to invoke any phase independently.
- **Pluggable project reality:** Let each repository define its own concrete verifiers (`.hstack/verifiers/`) so agent verification matches real product risk.
- **End-to-end team continuity:** One cohesive toolkit from idea → GitHub Spec & Vertical-Slice Tickets → teammate `hstack` implementation → verified Evidence Report.
- **Radical honesty:** Separate proven runtime facts from unverified assumptions in a concise closing Evidence Report.

### Non-Goals
- **Not a 50-skill playbook library:** No bloated taxonomy of micro-modes or rigid step-by-step templates for every task type.
- **Not a proprietary runtime or orchestrator:** `hstack` runs inside whichever agent harness you already use; it does not require a custom daemon or vendor SDK.
- **Not a proprietary tracker or custom MCP daemon:** Issue workflows use the standard `gh` CLI (with a local Markdown fallback), not a custom server or lock-in platform.
- **Not a prescriptive visual style guide:** Enforces observable craft qualities (hierarchy, state completeness, feedback, ergonomics), never one color palette, font, or framework.
- **Not blind autonomy by default:** High-impact or ambiguous work pauses for human alignment unless the user explicitly opts into `gate: auto`.

---

## 2. Request routing and the change loop

Route by the outcome the user wants. Inspect only the relevant sources for questions. Stop after answering, without edits, an alignment gate, or a verification run. An issue number alone in a question does not authorize implementation.

| Request | Route |
| --- | --- |
| “How can I delete the old command?” | Explain the steps and consequences. Leave the repo untouched. |
| “Create a test”, “Update the docs”, “Delete the old command” | Enter `hstack` even for tiny changes. Decide fast-path eligibility inside the skill. |
| “Why is the test failing? Fix it.” | Run one change loop and include the cause in the reply. |
| “Review #42 for regressions” | Report findings without applying fixes. |
| “Implement #42” | Load the ticket or parent Spec and follow its execution mode. |

Honor the scope and approval rules of explicitly requested standalone skills. If the request leaves it unclear whether to edit, clarify before writing.

### Change loop

`hstack` enforces a four-phase loop — **`Align → Build → Verify → Critique`** — driven either from a freeform prompt or directly from a **GitHub Issue (`#N`)** shaped via `hstack-spec`:

```text
  [Spec & Vertical-Slice Tickets (GitHub Issues)]  ◀── hstack-spec (Lead / Team)
                        │
                        ▼  (pick up ticket #N or freeform prompt)
    [1. Align] ──(optional human gate)──▶ [2. Build] ──▶ [3. Verify] ──▶ [4. Critique]
         ▲                                                                      │
         └─────────────── fix defects / unmet criteria / craft gaps ────────────┘
```

When started from a ticket (`hstack #42`), the agent loads `#42`, its linked parent Spec, and `Blocked by` dependencies before entering **Align**. When started on a **parent Spec (`hstack #10`)**, the parent agent acts as a **thin coordinator** — dispatching each ready vertical-slice ticket into a **fresh subagent** rather than accumulating multiple tickets in one bloated context window. The crucial design boundary remains between what `hstack` **constrains** and what it **leaves free**:

| Phase | What `hstack` Constrains | What `hstack` Leaves Free |
| :--- | :--- | :--- |
| **1. Align** | Plain-language **"In My Own Words"** restatement (goal, problem, assumptions, non-goals — no parroting) plus concise, testable acceptance criteria, target surfaces, and edge states before editing non-trivial code. | How the agent investigates the codebase or breaks down internal tasks. |
| **2. Build** | Nothing beyond respecting the agreed alignment/Contract and repository rules. **Zero forced micro-workflow.** | Architecture, language idioms, tool calls, edit order, and implementation style. |
| **3. Verify** | Must run the real artifact (tests, CLI, API, or live UI), exercise edge states, and run `.hstack/verifiers/`. | Which commands or runtime harnesses the agent chooses to gather real proof. |
| **4. Critique** | Skeptical, anti-self-praise check against the agreed alignment/Contract, [Philosophy](PHILOSOPHY.md), and active Domain Lens(es); emits the Evidence Report. | Whether critique runs in a fresh subagent/context or as an isolated self-audit pass (per host capability). |

---

## 3. User Control Model ("Minimal, With Real Control")

Lightweight steering should never mean giving up control. `hstack` gives the user three concrete control surfaces: **composable skills**, **explicit dials**, and **project-local verifiers** — backed by mandatory visibility in the final report.

### Composable 6-Skill Surface
Invoke the full loop or pull a single lever whenever you want tighter control:

| Skill | Purpose | When to Use |
| :--- | :--- | :--- |
| `hstack` | Full loop (`Align → Build → Verify → Critique`) from a freeform prompt, single GitHub ticket (`#42`), or multi-ticket Spec (`#10` via fresh subagents per ticket), honoring active `gate` and `rigor`. | Default entry point for teammates picking up tickets, executing multi-ticket Specs cleanly, or shipping features, fixes, and refactors with high trust. |
| `hstack-setup` | One-time repo onboarding: infers stack/verifiers, writes `.hstack/config.yaml` and `AGENTS.md`, safely migrates away from `mattpocock/skills` scaffolding, and offers opt-in removal of Matt's repo skills (leaving all other skills untouched). | First-time setup in a repo or migrating a repo off `mattpocock/skills` onto `hstack`. |
| `hstack-spec` | Shapes an idea, thread, or existing Spec into a **GitHub Spec Issue** and/or **vertical-slice (tracer-bullet) Ticket Issues** with blocking dependencies, sized for a single fresh context window and formatted for teammates running `hstack`. Always requires human approval before creating or editing remote issues. | When scoping work for a team or splitting a feature into independent, demoable tickets before implementation. |
| `hstack-align` | Read-only alignment checkpoint: restates your goal, problem, assumptions, and non-goals **in its own words** (no parroting, **no code edits**), plus concise acceptance criteria & edge states when moving toward implementation. | On messy, nuanced, or high-stakes prompts — or anytime you want to confirm the agent truly understood you before it touches code. |
| `hstack-verify` | Runs `.hstack/verifiers/` plus live runtime/UI/CLI/API checks on existing code and emits an Evidence Report. | After manual edits, PR review, or when an agent claims "done" without proof. |
| `hstack-critique` | Skeptical review against [Philosophy](PHILOSOPHY.md) and active domain craft lenses; catches slop, missing states, and weak ergonomics. | As a final taste/craft gate before merging or shipping. |

### Reply format

Use one bold lead-in for the current phase. Lead with the point, omit empty fields, and use short bullets for independent facts. Use a table when comparing options or reporting several checks. These are examples of separate replies.

> **In My Own Words** — Users need to preview an install without changing their workspace. The normal install should keep its current behavior.
>
> **Acceptance Contract** — The CLI lists planned writes on a dry run, leaves the destination and manifest untouched, and still installs without the flag.

Include material assumptions, exclusions, and decision-changing questions. Omit the contract when `hstack-align` only checks understanding.

> **Answer** — The default is `gate: align` in [the main skill](../skills/hstack/SKILL.md). It pauses before non-trivial edits. An inline override applies to one run.

Cite the relevant source or observed output. Say when the available evidence leaves an important question open.

> **Results** — Added an install preview. `PASS` — the dry run listed six skills and wrote no files. `PASS` — a normal install copied all six and recorded the destination.

> **Findings** — `NEEDS FIX` — the preview wrote the install manifest in an empty test home. Skip manifest writes in dry-run mode.

Use **Findings** for a standalone review. Order issues by impact, give evidence and a concrete fix, and state the scope and gaps if nothing surfaced. Merge review notes into **Results** when reporting verified changes.

### Team Workflow: GitHub Specs & Vertical-Slice Tickets
Teams use `hstack` end-to-end without juggling separate planning plugins:

- **Spec Issue (`hstack:spec`):** Captures plain-language goal and problem, resolved design decisions and non-goals, shared test/architecture seams, and the ordered list of child vertical-slice tickets.
- **Ticket Issue (`hstack:ticket`):** Self-contained for a cold start by any teammate or agent:
  - `Parent Spec:` `#<spec>` *(when part of a spec)*
  - `Blocked by:` `#<dep>` *(or `none`)*
  - `In Plain Words:` goal and why it matters
  - `Acceptance Contract:` observable end-to-end outcomes
  - `Edge States & Surfaces:` non-happy paths + active craft lenses (`ui`, `cli`, `api`, `library`, `systems`)
- **Approval Gate Before Publishing:** `hstack-spec` inspects the codebase first, asks only decision-changing questions, and presents the draft Spec / proposed vertical-slice tree for explicit confirmation before running `gh issue create`.
- **Teammate Handoff (`hstack #N`) & Frontier Check:** Running `hstack` on a ticket (`#42`) fetches `#42` plus its parent Spec, warns if any `Blocked by` issue is still open, re-verifies alignment against current `main`, and runs the full loop. Pointing `hstack` at a parent Spec (`#10`) lists which child tickets are **ready** vs. **blocked** so the teammate chooses what to implement next.

### Context-Preserving Spec Execution (Subagent Orchestration)
Executing a multi-ticket Spec in one long conversation degrades context and compounds confirmation bias. When running `hstack #10` (a parent Spec), `hstack` preserves clean context boundaries through five rules:

- **Thin Coordinator:** The parent agent does not write ticket code directly. It tracks only the Spec, dependency graph (`Blocked by`), frontier state (`ready` / `in-progress` / `done` / `blocked`), and compact **Evidence Reports** returned by workers — keeping raw diffs, test logs, and exploration noise out of the parent context.
- **Explicit Worker Brief:** Because subagents may not auto-inherit repo skills, the parent explicitly passes ticket `#N`, the parent Spec summary, active `.hstack/config.yaml` dials, and exact paths to relevant domain lens reference file(s) (`ui.md`, `cli.md`, `api.md`, `systems.md`).
- **Flat 1-Level Delegation & Tiered Verification (`Workers → Spec-End Evaluator`):**
  1. For each ready ticket `#N`, the parent dispatches a fresh **Worker Subagent** that re-checks `#N` against current `main` and runs `Build → Verify` **non-blocking** (tickets shaped by `hstack-spec` are already human-approved), returning a compact change summary + proof. Only on material drift, contradiction, or a blocker does it stop and return `BLOCKED / DRIFT` to the parent to surface to the human — preventing subagent-to-user pause deadlocks.
     - Under `rigor: fast` or `standard` *(default)*, each Worker runs **scoped proof only** (targeted verification for `#N`'s own Acceptance Contract + fast tests for touched files/modules), skipping heavy repo-wide `.hstack/verifiers/`, full E2E sweeps, and per-ticket Critics.
     - Under `rigor: strict`, each ticket runs full Verify plus a separate fresh **Critic Subagent** flat from the parent (capped at 2 retries).
  2. At the end of the Spec (or when the user stops at a partial milestone), the parent dispatches **one fresh Evaluator Subagent** (routed via `models.critic`) with the Spec Acceptance Contract, compact per-ticket summaries, active `.hstack/verifiers/`, and Domain Lens path(s). Because it did not write the code, it has zero builder self-praise bias: it runs all `.hstack/verifiers/` and live end-to-end checks (pulling specific diffs only where warranted), skeptically critiques the cohesive Spec (skipped under `rigor: fast`), and produces the consolidated **Spec Evidence Report**. Fix cycles dispatch a targeted Fix Worker and **incrementally re-verify** only failed criteria + affected regressions (capped at 2 retries).
  *(Orchestrating everything flat from the parent eliminates builder bias, cuts `N-1` redundant full-suite/Critic passes, and works on every subagent-capable harness without requiring nested subagents.)*
- **Sequential Default, Isolated Parallel Frontier:** By default (`concurrency: 1`), ready tickets execute sequentially in fresh subagents to prevent workspace collisions. Parallel execution (`concurrency > 1`) activates only when the user opts in **and** the host provides isolated workspaces/worktrees per worker; the parent integrates clean merges and runs a quick post-merge build/touched-test check before unlocking the next frontier.
- **Unified Pacing via `gate`:** `gate: align` confirms each ready frontier before dispatch; `gate: checkpoint` confirms each ticket and before final handoff; `gate: auto` runs the DAG end-to-end unless blocked or drifted.
- **Model Routing (`models:`):** `models.worker` and `models.critic` accept a single value or an **ordered preference/fallback list** of portable hints (`inherit`, `fast`, `strong`, `cross-provider`) and/or `<provider/model>` pins. If the host exposes a sanctioned usage/quota check, prefer the first eligible entry with headroom; on rate-limit, quota, or capacity errors, advance to the next **user-approved** entry and record the switch in the Evidence Report. Portable hints degrade cleanly to `inherit` on single-model hosts (logged under **Unverified** when `rigor: strict`); unlisted models are never silently substituted — if every entry in the list is unavailable or exhausted, stop and ask the user.

### Control Dials (`.hstack/config.yaml` + Inline Overrides)
`hstack` requires **zero config** to start — sensible defaults apply automatically. When you want repository-wide defaults, add `.hstack/config.yaml`, and override any dial inline in a prompt (e.g., *"use hstack strict, gate=checkpoint"* or *"gate=auto"*). GitHub convention defaults use labels `hstack:spec` and `hstack:ticket`.

```yaml
# .hstack/config.yaml — all fields optional; inline prompt overrides win.

# Human-in-the-loop pacing (prompts, single tickets, and Spec frontiers):
#   align      - pause after Align on non-trivial prompts, and before each ready Spec frontier (default)
#   checkpoint - pause before building/each ticket AND before final handoff
#   auto       - emit brief Align summary and run end-to-end unless blocked or drifted
gate: align

# Verification & critique depth:
#   fast       - core automated checks + happy-path runtime smoke proof
#   standard   - full Contract verification + key edge states + skeptical craft critique (default)
#   strict     - adversarial edge probing + isolated critic pass + zero silent unverified gaps
rigor: standard

# Active Domain Craft Lenses (keeps irrelevant rules out of context):
#   auto       - infer from touched files/project type (default)
#   or explicit list: [ui, cli, api, library, systems]
surfaces: auto

# Multi-ticket concurrency for Spec runs (`hstack #10`):
#   1          - sequential fresh subagents (safest, default)
#   N (> 1)    - parallel ready frontier (used only when host provides isolated worktrees)
concurrency: 1

# Issue tracker & publishing (convention defaults: GitHub via `gh`, labels `hstack:spec` / `hstack:ticket`):
tracker: github             # github | local (.hstack/tickets/)
post_evidence: prompt       # never | prompt (default) | auto

# Optional subagent model/provider preferences (single value or ordered fallback list):
#   Portable hints: inherit | fast | strong | cross-provider (fall back cleanly to inherit if unsupported)
#   Explicit pins:  <provider/model> (never silently substituted; advances only through entries you list)
#   On quota/rate-limit/capacity errors (or low headroom if host exposes usage checks), advance to next entry.
models:
  worker: [inherit, fast]
  critic: [cross-provider, inherit]

# Optional repo-specific verification commands or Markdown check specs:
verifiers:
  - .hstack/verifiers/smoke.sh
```

### Team Guardrails & Trivial Fast-Path
- **Claiming check:** Before starting ticket `#N`, inspect its assignees, linked open PRs, and recent comments; warn and pause if another teammate already appears to be working on `#N`.
- **Git & remote boundary:** Never push branches, open PRs, comment on issues, or close issues without explicit user approval (or `post_evidence: auto` for evidence comments). Default local hygiene: one clean branch per ticket (or one Spec branch with one atomic commit per ticket).
- **Trivial Fast-Path:** Do not trigger full `Align` pause and Critic ceremony on tiny, unambiguous, single-concern edits (e.g., typo/copy tweak, obvious 1-file fix with a clear repro). Use the full loop whenever changes affect user-facing behavior/UI, cross components, alter public APIs/schemas/state, carry ambiguous intent, or come from a ticket/Spec.

### Project-Local Verifiers (`.hstack/verifiers/`) & Shell Shims
Repositories can drop plain executable scripts (`smoke.sh`, `verify-api.sh`) or concise Markdown check specs (`checkout-flows.md`) into `.hstack/verifiers/`.
- Because verifiers are ordinary files and shell commands, **every coding agent with a terminal runs them identically** — no custom SDK or plugin hook required.
- Verifiers encode durable repository invariants (*"CLI `--json` output stays valid JSON"*, *"all primary routes render without console errors"*, *"idempotency key prevents duplicate charge"*).
- **Transparent `PATH` Shims (`skills/hstack-setup/assets/shims/`):** Optional zero-dependency wrappers (`cargo`, `bun`, `bunx`, `playwright`, `vitest`, `jest`, `pytest`, `go`, `tsc`, `vite`, `npm`, `pnpm`) bundled inside `hstack-setup` so `hstack-setup` can install only the tools a repo needs via `scripts/install-shims.sh` (even when installed via `npx skills add`), or installed in bulk via `scripts/install.sh --shims`. In non-interactive agent shells (non-TTY), they compact noisy test/build streams into pass/fail counts, duration, and focused failure diagnostics while preserving exact exit codes and saving the full raw log to disk. Interactive human terminals (TTY), structured-output flags (`--json`, `--reporter`, `--format`, `--list`, `--watch`, `--help`), non-test/build subcommands, and `HSTACK_RAW=1` pass through raw automatically (`HSTACK_SHIMS=1` forces compaction in a TTY).

### Evidence Report

Use **Results** for changes and verification, including one consolidated report per parent Spec. State the outcome, then give the minimum evidence needed to assess each criterion.

- Mark each executed criterion `PASS` or `FAIL` with observed proof such as an exit code, response, or UI state. Include edge cases and their outcomes.
- Mark skipped or blocked checks **Unverified** and explain why. Never count them as passing.
- Fold in consequential review findings, fixes, and trade-offs. Avoid duplicate reports or raw logs.

---

## 4. Agent-Agnostic Packaging & Open Standards

### Thin `AGENTS.md` Entry Point
The [workflow snippet](../templates/.hstack/AGENTS.snippet.md) gives agents the routing and reply rules without loading the full skill for inquiries. `hstack-setup` proposes these rules for new and existing repositories. The [root instructions](../AGENTS.md) route changes to the local skill when working on hstack itself.

### Open Agent Skills (`agentskills.io` `SKILL.md` Standard)
Each of the 6 skills follows the open `agentskills.io` layout for progressive disclosure:

```text
skills/
└── <skill-name>/
    ├── SKILL.md       # YAML frontmatter (name, description) + lean imperative loop rules
    ├── references/    # Loaded ONLY when needed (e.g., ui.md, cli.md, api.md, systems.md)
    └── scripts/       # Optional helper scripts runnable by any shell-capable agent
```

- **Frontmatter constraints:** `name` is `<= 64` lowercase alphanumeric/hyphen characters matching the directory name; `description` is concise (`<= 1024` chars) so discovery across tools costs near-zero tokens until invoked.
- **Progressive disclosure of Domain Lenses:** Craft lenses live in `references/` (`ui.md`, `cli.md`, `api.md`, `systems.md`). A backend-only task never pays the token cost of UI rules, and a frontend task never loads systems memory-bounding rules unless both surfaces are touched.

### Graceful Capability Degradation
Agents differ in available tools (shell only vs. browser/MCP vs. subagents). `hstack` preserves high trust across all three tiers without vendor lock-in:

| Host Tier | Available Tools | How `hstack` Executes |
| :--- | :--- | :--- |
| **Full** *(e.g., IDE/desktop harness with subagents + browser)* | Shell + UI/browser automation + subagents | Executes live UI/runtime interaction; on multi-ticket Specs, dispatches a fresh **Worker Subagent** per ticket (scoped proof under `fast`/`standard`, using isolated worktrees when `concurrency > 1`) plus a fresh Spec-end **Evaluator Subagent** (and per-ticket Critic under `strict`) flat from the parent, honoring `models.worker` and `models.critic` when the host supports model/provider routing. |
| **Mid** *(browser/MCP capable, single-agent)* | Shell + UI/browser automation | Executes live UI/runtime interaction and structured self-critique; on multi-ticket Specs, displays the ready frontier, runs **one** selected ticket cleanly, and prompts for a fresh session before starting the next ticket to prevent context rot. |
| **Minimal** *(terminal-only, single-agent)* | Shell + test/CLI/HTTP tools | Runs build, test suites, CLI binaries, HTTP endpoints, DOM/accessibility assertions, and `.hstack/verifiers/` plus self-critique; logs visual gaps under **Unverified**; on multi-ticket Specs, executes **one** selected ticket per session and prompts for a fresh session before the next. |

**Issue Tracker Portability:** GitHub specs and tickets run through the standard `gh` CLI (zero vendor lock-in). When `gh` is unavailable, unauthenticated, or `tracker: local` is configured, `hstack-spec` and `hstack` read and write plain Markdown files in `.hstack/tickets/`.

### Distribution & Installation
Because `hstack` uses standard `SKILL.md` directories, repositories and users can install skills directly with standard ecosystem tooling (`npx skills` / `.agents/skills/`, `.claude/skills/`, `.cursor/skills/`) or via the zero-dependency [install.sh](../scripts/install.sh) script (including `--target antigravity-plugin`, backed by the bundled `skills/hstack-setup/assets/antigravity/` and `install-antigravity-plugin.sh` so `hstack-setup` can also auto-detect Antigravity and offer opt-in install when all 6 skills are installed together, e.g., via `npx skills add`).

---

## 5. Planned Repository Layout & Roadmap

### Target Layout *(Planned across Phases 2–3)*

```text
hstack/
├── README.md
├── AGENTS.md                        # Minimal repo guidance for agents working on hstack itself
├── docs/
│   ├── PHILOSOPHY.md                # Universal laws, retention principles, domain lenses
│   ├── ARCHITECTURE.md              # Loop, user controls, packaging, capability tiers
│   └── CALIBRATION.md               # Phase 4 cross-agent dogfooding & calibration results
├── skills/
│   ├── hstack/                      # Full loop + domain reference lenses (ui, cli, api, systems)
│   ├── hstack-setup/                # Repo onboarding, upgrades, bundled shims & migration from mattpocock/skills
│   │   ├── assets/shims/            # Transparent PATH shims (bin/ + lib/) bundled for npx skills
│   │   └── scripts/install-shims.sh # Selective per-tool shim installer invoked by hstack-setup
│   ├── hstack-spec/                 # Spec & vertical-slice GitHub ticket author (approval-gated)
│   ├── hstack-align/                # Standalone "in your own words" alignment & contract skill (read-only)
│   ├── hstack-verify/               # Standalone runtime verification + Evidence Report skill
│   └── hstack-critique/             # Standalone skeptical craft & anti-slop review skill
├── templates/
│   └── .hstack/                     # Starter config.yaml, spec/ticket templates, AGENTS snippet
│       └── verifiers/               # Sample smoke, CLI, API, and UI verifiers
└── scripts/
    ├── install.sh                   # Zero-dependency copy/symlink installer + --init + --shims + --update/--update-all
    └── validate-skills.sh           # Spec linter (frontmatter, links, line budgets, config parity)
```

### Phased Roadmap
1. **Phase 1 — Foundation & Architecture Spec *(completed)*:** Lock in [PHILOSOPHY.md](PHILOSOPHY.md), [ARCHITECTURE.md](ARCHITECTURE.md), and [README.md](../README.md) for human review before writing prompts or scripts.
2. **Phase 2 — Core Skills & Templates *(completed)*:** Author the 6 `SKILL.md` packages, the 4 lazy-loaded domain reference lenses (`ui.md`, `cli.md`, `api.md`, `systems.md`), root `AGENTS.md`, and starter `templates/.hstack/` (`config.yaml`, `spec-template.md`, `ticket-template.md`, `AGENTS.snippet.md`).
3. **Phase 3 — Validation, Example Verifiers & Installer *(completed)*:** Add `scripts/validate-skills.sh`, sample `.hstack/verifiers/` across UI/CLI/API/smoke projects, and the zero-dependency `scripts/install.sh` installer.
4. **Phase 4 — Cross-Agent Dogfooding & Calibration *(completed — initial calibration)*:** Tested across `Codex (gpt-6.3-astra)` and `Antigravity (claude-sonnet-5-5, gemini-pro-orchestrator-neon)`, calibrating scripts, verifiers, and skill rubrics in [CALIBRATION.md](CALIBRATION.md).
