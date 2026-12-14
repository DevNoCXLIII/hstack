<img src="assets/icon.svg" width="64" height="64" alt="">

# hstack

**High-trust agent skills for real software — not "compiles, looks good!"**

Frontier coding models rarely fail because they need 50 rigid playbooks. Heavy frameworks try to help by owning the whole process, taking away your control and burying bugs in ceremony. Bare agents fail in the opposite direction: they guess silently, compile once, and declare victory without ever running the real software in human hands.

`hstack` takes a third path: **6 small, composable skills** that hold the verification and craft bar firm while leaving you and the model free to think. Works with any model and any agent that speaks `SKILL.md` or shell commands.

## Installation (30-second setup)

### 1. Get the skills

Install globally (`-g`, recommended) via `npx skills`. Works with **private repos** over SSH (or `gh auth login`):

```bash
npx skills add git@github.com:DevNoCXLIII/hstack.git -g
```

To update later:

```bash
npx skills update -g
```

<details>
<summary><strong>Per-repository install (checked into a project)</strong></summary>

```bash
npx skills add git@github.com:DevNoCXLIII/hstack.git
```

Update anytime with `npx skills update`.

</details>

<details>
<summary><strong>Offline / Zero-Node installer (<code>scripts/install.sh</code>)</strong></summary>

From a local clone of this repo:

```bash
# Global install (skills + all shims)
./scripts/install.sh --target all --global --mode copy --shims

# Per-repository install
./scripts/install.sh --target agents --dest /path/to/repo --init --shims

# Pull latest and update all recorded global + repo targets (never overwrites .hstack/config.yaml)
./scripts/install.sh --pull --update-all          # add --dry-run to preview first
```

</details>

### 2. Run `hstack-setup`

In your agent, run `hstack-setup` once per repo. With your approval, it will:

- Infer your stack and write a lean `.hstack/config.yaml` (8 optional dials) + thin `AGENTS.md` snippet
- Let you pick primary and fallback `models:` for Workers and Critics
- Install only the **transparent shell shims** your repo actually needs (e.g., `cargo` for Rust; `bun`, `tsc`, `vitest` for TypeScript)
- Safely upgrade existing `.hstack/` configs or migrate off `mattpocock/skills` while leaving unrelated skills untouched

### 3. You're ready to go.

Run `hstack` on any task, `hstack #42` on a ticket, or `hstack #10` on a full multi-ticket Spec.

---

## Why `hstack` Exists

`hstack` fixes the five failure modes that actually waste engineering time with coding agents:

### #1: The Agent Built the Wrong Thing Cleanly

**The Problem.** You give a nuanced prompt. The agent starts editing immediately, fills in ambiguities silently, and 20 minutes later hands you a clean diff for the wrong requirement.

**The Fix.** [**`hstack-align`**](skills/hstack-align/SKILL.md) (and Phase 1 of [**`hstack`**](skills/hstack/SKILL.md)) forces a read-only **"In My Own Words"** restatement—goal, assumptions, non-goals, and testable acceptance criteria—before a single line of code is edited.

### #2: "Tests Pass, Looks Good!" (False-Done)

**The Problem.** Agents stop at typechecks, compilation, or mocked unit tests without ever running the live UI, CLI, or API across empty states, bad inputs, or real error paths.

**The Fix.** [**`hstack-verify`**](skills/hstack-verify/SKILL.md) and project-local **`.hstack/verifiers/`** require executing the real running artifact and closing every run with a compact **Evidence Report** separating proven runtime facts from explicit **Unverified / Gaps**.

### #3: Self-Praise Bias & Generic Slop

**The Problem.** The agent that wrote the code grades its own work gently—missing clipped layouts, weak CLI error messages, leaky API contracts, or unnecessary abstractions.

**The Fix.** [**`hstack-critique`**](skills/hstack-critique/SKILL.md) runs a skeptical, anti-slop review (routed to a fresh cross-provider Critic when available) backed by lazy-loaded **Domain Craft Lenses** ([ui.md](skills/hstack/references/ui.md), [cli.md](skills/hstack/references/cli.md), [api.md](skills/hstack/references/api.md), [systems.md](skills/hstack/references/systems.md))—observable engineering qualities, zero aesthetic clichés.

### #4: Context Rot on Multi-Ticket Features

**The Problem.** Building an entire feature in one long conversation bloats context, blurs ticket boundaries, and burns tokens re-running full suites after every small step.

**The Fix.** [**`hstack-spec`**](skills/hstack-spec/SKILL.md) shapes ideas into GitHub Specs (`hstack:spec`) and cold-start vertical-slice tickets (`hstack:ticket`). Running `hstack #10` acts as a thin coordinator: each ticket runs in a fresh Worker subagent with scoped proof, followed by one fresh Spec-end Evaluator with zero builder bias.

### #5: Noisy Test & Build Logs Eating Context

**The Problem.** Raw `cargo test`, `playwright`, `vitest`, `pytest`, or `tsc` output dumps thousands of lines into the agent's context window.

**The Fix.** **Transparent Shell Shims** bundled inside `hstack-setup` (`cargo`, `bun`, `bunx`, `playwright`, `vitest`, `jest`, `pytest`, `go`, `tsc`, `vite`, `npm`, `pnpm`). In non-interactive agent shells they compact output to pass/fail counts, duration, failure diagnostics, and the full log path while preserving exact exit codes. Interactive human terminals and `HSTACK_RAW=1` pass through raw automatically.

---

## The 6 Skills

```text
  [Idea / Prompt / GitHub Spec & Tickets]  ◀── hstack-spec
                       │
                       ▼
    1. Align ──(gate)──▶ 2. Build ──▶ 3. Verify ──▶ 4. Critique
        ▲                                                 │
        └──────── fix defects, edge gaps, or slop ────────┘
```

### Core Workflow

- **[hstack](skills/hstack/SKILL.md)** — Full `Align → Build → Verify → Critique` loop. Works on a freeform prompt (`hstack`), a single ticket (`hstack #42`), or a multi-ticket Spec (`hstack #10`) with tiered verification and inline overrides (e.g. `rigor=strict, gate=auto`).
- **[hstack-spec](skills/hstack-spec/SKILL.md)** — Inspects the codebase first, asks only decision-changing questions, and authors an approval-gated GitHub Spec and vertical-slice tickets.
- **[hstack-setup](skills/hstack-setup/SKILL.md)** — One-time repo onboarding, existing-repo upgrades, selective shell shim installation (`scripts/install-shims.sh`), `models:` routing, and safe migration from `mattpocock/skills`.

### Standalone Levers

Pull any phase on its own whenever you want tighter control:

- **[hstack-align](skills/hstack-align/SKILL.md)** — Read-only comprehension & acceptance contract checkpoint (never edits files).
- **[hstack-verify](skills/hstack-verify/SKILL.md)** — Standalone live runtime verification and Evidence Report on existing code or PRs.
- **[hstack-critique](skills/hstack-critique/SKILL.md)** — Standalone skeptical craft and anti-slop review before merging or shipping.

---

## Control Without Bloat

`hstack` works with zero config. When you want repo-wide defaults, [templates/.hstack/config.yaml](templates/.hstack/config.yaml) exposes 8 clean dials (`gate`, `rigor`, `surfaces`, `concurrency`, `tracker`, `post_evidence`, `models`, `verifiers`), paired with plain executable verifiers in `.hstack/verifiers/` ([smoke.sh](templates/.hstack/verifiers/smoke.sh), [cli-check.sh](templates/.hstack/verifiers/cli-check.sh), [api-check.sh](templates/.hstack/verifiers/api-check.sh), [ui-checklist.md](templates/.hstack/verifiers/ui-checklist.md)).

## Docs & Validation

Validate skills, frontmatter, links, line budgets, and 8-key config parity locally or in CI:

```bash
./scripts/validate-skills.sh
```

- [Philosophy](docs/PHILOSOPHY.md) — The five universal laws of premium software, earned retention, vertical slicing, and domain craft lenses.
- [Architecture](docs/ARCHITECTURE.md) — The 4-phase loop, GitHub Specs & tickets workflow, subagent-isolated execution, user controls, and Evidence Report contract.
- [Calibration](docs/CALIBRATION.md) — Cross-agent dogfooding results, planted failure fixture scores, and honest harness gaps.
- [AGENTS.md](AGENTS.md) — Repository invariants for contributors and agents working on `hstack`.

## Status

**Phase 4 Complete (Initial Calibration): Ready for External Dogfooding.** Tested live across Codex and Antigravity (`claude-sonnet-5-5`, `gemini-pro-orchestrator-neon`); Claude Code, Cursor, and OpenCode CLI passes remain unverified externally.
