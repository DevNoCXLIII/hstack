<img src="assets/icon.svg" width="64" height="64" alt="">

# hstack

**An agent-agnostic, minimal-steering, high-trust verification and craft loop for all software.**

Frontier coding models rarely fail because they lack step-by-step playbooks; they fail when they declare "done" from compilation alone without running, testing, and critically evaluating the real software in human hands. `hstack` holds the verification and craft bar firm while leaving the model free to think.

## How It Works

```text
  [Idea / Prompt / GitHub Spec & Tickets]  ◀── hstack-spec
                       │
                       ▼
    1. Align ──(gate)──▶ 2. Build ──▶ 3. Verify ──▶ 4. Critique
        ▲                                                 │
        └──────── fix defects, edge gaps, or slop ────────┘
```

- **Reality-first verification:** Compilation is not proof. Agents run the live UI, CLI, API, or library across happy paths and edge states and close with a concrete **Evidence Report** (including any unverified gaps).
- **Timeless craft, zero clichés:** Enforces observable qualities (hierarchy, responsiveness, edge honesty, consumer-centric APIs, explicit invariants) via lazy-loaded domain lenses—never hardcoded fonts, palettes, or frameworks.
- **Minimal steering, real control:** Six open `agentskills.io` skills, 8 optional dials in `.hstack/config.yaml`, and plain shell verifiers in `.hstack/verifiers/`—portable across Claude Code, Codex, Cursor, Antigravity, OpenCode, and any shell-capable agent.

## Quick Start

### 1. Install `hstack` (Default: `npx skills`)

Install globally (`-g`, recommended) or per-repository (omit `-g`). Works with **private repos** via SSH (or `gh auth login`):

```bash
npx skills add git@github.com:DevNoCXLIII/hstack.git -g
```

*(If your fork/repo is public, you can also use the shorthand `npx skills add <owner>/hstack -g`.)*

### 2. Onboard Any Repository

Open your coding agent inside a repository and run `hstack-setup`. It inspects your stack, proposes `.hstack/config.yaml`, `AGENTS.md`, starter verifiers, `models:` routing, and installs only the **transparent shell shims** your repo needs (e.g., `cargo` for Rust, `bun`/`tsc`/`vitest` for TypeScript)—and safely migrates off `mattpocock/skills` if present (always approval-gated, leaving unrelated skills untouched).

### Updating `hstack`

```bash
npx skills update
```

When a release adds new `.hstack/config.yaml` keys, `AGENTS.md` guidance, or updated shims, run `hstack-setup` inside an existing repository to review and apply only the minimal diff.

<details>
<summary>Alternative: Offline / Zero-Node Installer (<code>scripts/install.sh</code>)</summary>

If you prefer a local git clone without Node/`npx`:

```bash
# Global install (skills + all shims)
./scripts/install.sh --target all --global --mode copy --shims

# Per-repository install
./scripts/install.sh --target agents --dest /path/to/repo --init --shims

# Pull latest and update all recorded global + repo targets (never overwrites .hstack/config.yaml)
./scripts/install.sh --pull --update-all          # add --dry-run to preview first
```

</details>

## Daily Usage

Invoke the full loop or pull any single lever in your prompt (override any config dial inline, e.g. *"use hstack rigor=strict, gate=auto"*):

```text
hstack                  # Full loop on a freeform task
hstack #42              # Pick up a single GitHub ticket with parent Spec context
hstack #10              # Run a multi-ticket Spec via fresh subagents + Spec-end Evaluator
hstack-spec             # Shape an idea into a GitHub Spec & vertical-slice tickets
```

### Composable Skills

| Skill | Purpose |
| :--- | :--- |
| [hstack](skills/hstack/SKILL.md) | Full `Align → Build → Verify → Critique` loop (freeform, single ticket `#N`, or thin-coordinator Spec `#10` with tiered verification). Lazy-loads lenses: [ui.md](skills/hstack/references/ui.md), [cli.md](skills/hstack/references/cli.md), [api.md](skills/hstack/references/api.md), [systems.md](skills/hstack/references/systems.md). |
| [hstack-setup](skills/hstack-setup/SKILL.md) | Approval-gated repo onboarding, existing-repo upgrades, needed shell shim installation, `models:` routing, and safe migration from `mattpocock/skills`. |
| [hstack-spec](skills/hstack-spec/SKILL.md) | Approval-gated Spec (`hstack:spec`) & vertical-slice ticket (`hstack:ticket`) author. |
| [hstack-align](skills/hstack-align/SKILL.md) | Read-only `"In My Own Words"` comprehension and acceptance contract checkpoint. |
| [hstack-verify](skills/hstack-verify/SKILL.md) | Standalone runtime verification and Evidence Report. |
| [hstack-critique](skills/hstack-critique/SKILL.md) | Standalone skeptical craft and anti-slop review. |

## Configuration, Verifiers & Shell Shims

- **Zero-config defaults, 8 explicit dials:** [templates/.hstack/config.yaml](templates/.hstack/config.yaml) exposes `gate`, `rigor`, `surfaces`, `concurrency`, `tracker`, `post_evidence`, `models`, and `verifiers`. Also included: [spec-template.md](templates/.hstack/spec-template.md), [ticket-template.md](templates/.hstack/ticket-template.md), and [AGENTS.snippet.md](templates/.hstack/AGENTS.snippet.md).
- **Project-local verifiers:** Drop plain scripts or check specs into `.hstack/verifiers/` so every agent verifies the same invariants (samples: [smoke.sh](templates/.hstack/verifiers/smoke.sh), [cli-check.sh](templates/.hstack/verifiers/cli-check.sh), [api-check.sh](templates/.hstack/verifiers/api-check.sh), [ui-checklist.md](templates/.hstack/verifiers/ui-checklist.md)).
- **Transparent shell shims (`skills/hstack-setup/assets/shims/`):** Optional `PATH` wrappers bundled inside `hstack-setup` for noisy test/build tools (`cargo`, `bun`, `bunx`, `playwright`, `vitest`, `jest`, `pytest`, `go`, `tsc`, `vite`, `npm`, `pnpm`). In non-interactive agent shells they compact output into pass/fail counts, duration, failure diagnostics, and the full log path while preserving exact exit codes. Interactive human terminals and `HSTACK_RAW=1` pass through raw automatically.

## Validation & Documentation

Validate skills, frontmatter, links, line budgets, and 8-key config parity locally or in CI:

```bash
./scripts/validate-skills.sh
```

- [Philosophy](docs/PHILOSOPHY.md) — Why `hstack` exists, the five universal laws of premium software, earned retention, vertical slicing, and domain craft lenses.
- [Architecture](docs/ARCHITECTURE.md) — The 4-phase loop, GitHub Specs & tickets workflow, subagent-isolated execution, user controls, Evidence Report contract, and packaging.
- [Calibration](docs/CALIBRATION.md) — Cross-agent dogfooding results, planted failure fixture scores, and honest harness gaps.
- [AGENTS.md](AGENTS.md) — Repo invariants for contributors and agents working on `hstack` itself.

## Status

**Phase 4 Complete (Initial Calibration): Ready for External Dogfooding.** Tested live across Codex and Antigravity (`claude-sonnet-5-5`, `gemini-pro-orchestrator-neon`); Claude Code, Cursor, and OpenCode CLI passes remain unverified externally.
