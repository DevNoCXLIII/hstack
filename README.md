<img src="assets/icon.svg" width="64" height="64" alt="">

# hstack

**An agent-agnostic, minimal-steering, high-trust verification and craft loop for all software.**

Frontier coding models rarely fail because they need 50 step-by-step playbooks; they fail when they declare "done" from compilation alone without running, testing, and critically evaluating the real software in human hands. `hstack` holds the bar firm while leaving the model free to think.

## Core Thesis

- **Reality-first verification:** Compilation is not proof. Agents must exercise the running UI, CLI, API, or library across happy paths and edge states and report concrete observed evidence.
- **Timeless craft across all software:** Built on observable qualities distilled from enduring software (hierarchy, responsiveness, edge honesty, consumer-centric APIs, explicit invariants) rather than aesthetic clichés.
- **Minimal steering, real human control:** Six composable skills (`hstack`, `hstack-setup`, `hstack-spec`, `hstack-align`, `hstack-verify`, `hstack-critique`), GitHub Issues specs & vertical-slice tickets, 8 clean dials (`gate`, `rigor`, `surfaces`, `concurrency`, `tracker`, `post_evidence`, `models`, `verifiers`) in `.hstack/config.yaml`, and pluggable `.hstack/verifiers/` scripts — one cohesive toolkit with zero vendor lock-in.

## What's Included

- **Skills (`agentskills.io` `SKILL.md`):**
  - [hstack](skills/hstack/SKILL.md) — Full `Align → Build → Verify → Critique` loop (freeform prompt, single ticket `#N`, or thin-coordinator Spec `#10`), with lazy-loaded lenses: [ui.md](skills/hstack/references/ui.md), [cli.md](skills/hstack/references/cli.md), [api.md](skills/hstack/references/api.md), [systems.md](skills/hstack/references/systems.md).
  - [hstack-setup](skills/hstack-setup/SKILL.md) — Approval-gated repo onboarding (`models:` routing + verifiers) & safe migration from `mattpocock/skills` (keeps other skills untouched).
  - [hstack-spec](skills/hstack-spec/SKILL.md) — Approval-gated Spec & vertical-slice ticket author (`hstack:spec` / `hstack:ticket`).
  - [hstack-align](skills/hstack-align/SKILL.md) — Read-only `"In My Own Words"` comprehension & contract checkpoint.
  - [hstack-verify](skills/hstack-verify/SKILL.md) — Standalone runtime verification and Evidence Report.
  - [hstack-critique](skills/hstack-critique/SKILL.md) — Standalone skeptical craft & anti-slop review.
- **Templates (`templates/.hstack/`):** [config.yaml](templates/.hstack/config.yaml), [spec-template.md](templates/.hstack/spec-template.md), [ticket-template.md](templates/.hstack/ticket-template.md), [AGENTS.snippet.md](templates/.hstack/AGENTS.snippet.md), plus sample [verifiers/](templates/.hstack/verifiers/) ([smoke.sh](templates/.hstack/verifiers/smoke.sh), [cli-check.sh](templates/.hstack/verifiers/cli-check.sh), [api-check.sh](templates/.hstack/verifiers/api-check.sh), [ui-checklist.md](templates/.hstack/verifiers/ui-checklist.md)).
- **Shell Shims (`shims/`):** Transparent `PATH` shims for noisy test runners & builds (`cargo`, `bun`, `bunx`, `playwright`, `vitest`, `jest`, `pytest`, `go`, `tsc`, `vite`, `npm`, `pnpm`). Auto-compacts in non-interactive agent shells (pass/fail counts + failure diagnostics + full log path), passes through raw in interactive human terminals or with `HSTACK_RAW=1`.
- **Scripts (`scripts/`):** [install.sh](scripts/install.sh) and [validate-skills.sh](scripts/validate-skills.sh).
- **Repo Guidance:** [AGENTS.md](AGENTS.md).

## Quick Start

Install into any repository (supports `--target agents|antigravity|claude|cursor|codex|all|<path>`, `--dry-run`, `--mode symlink`, `--global`):

```bash
./scripts/install.sh --target agents --dest /path/to/repo --init --shims
```

To install only the transparent shell shims globally and enable them for agent shells:

```bash
./scripts/install.sh --shims-only --global --mode symlink
export PATH="$HOME/.hstack/shims/bin:$PATH"
```

Or install via standard `agentskills.io` tooling (`npx skills add <this-repo>`), then run `hstack-setup` inside your repository to configure `.hstack/config.yaml` and migrate safely off `mattpocock/skills`.

Validate repository skills, links, and invariants locally or in CI:

```bash
./scripts/validate-skills.sh
```

## Documentation

- [Philosophy](docs/PHILOSOPHY.md) — Why `hstack` exists, the five universal laws of premium software, earned retention vs. dark patterns, vertical slicing for teams/agents, and domain craft lenses across UI, CLI, API, and systems.
- [Architecture](docs/ARCHITECTURE.md) — The `Align → Build → Verify → Critique` loop, GitHub Specs & Vertical-Slice Tickets team workflow, subagent-isolated spec execution, user control model, Evidence Report contract, `AGENTS.md` / `SKILL.md` packaging, and roadmap.
- [Calibration](docs/CALIBRATION.md) — Phase 4 cross-agent dogfooding results, planted failure fixture scores, honest harness gaps, and calibrations applied.

## Status

**Phase 4 Complete (Initial Calibration): Ready for External Dogfooding.** Tested live across Codex and Antigravity (`claude-sonnet-5-5`, `gemini-pro-orchestrator-neon`); Claude Code, Cursor, and OpenCode CLI passes remain unverified externally.
