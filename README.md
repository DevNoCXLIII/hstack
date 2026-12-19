<img src="assets/icon.svg" width="56" height="56" alt="hstack">

# hstack

**Agent-agnostic verification and craft loop with minimal prompt overhead.** Six open `SKILL.md` packages keep coding agents honest about running software while cutting context and log bloat.

## Why hstack exists

Frontier coding models fail in two predictable ways:

1. **False-done:** They edit code, see a green build or typecheck, and declare victory over broken flows, missing edge states, or generic UI.
2. **Process theater:** Heavy prompt frameworks bury capable models in dozens of playbooks, burning tokens and fighting the model's judgment.

**The main idea:** *Constrain the bar (outcomes, taste, evidence); leave the path free.* Agree on what success looks like, let the model pick the implementation path, force execution against the real artifact, and separate building from skeptical critique.

## How it works

```text
Inquiry ─────────────────────────────▶ Answer (read-only, cites source, stops)
Tiny edit ───────────────────────────▶ Edit → targeted check → Results
Change / #N ──▶ Align → Build → Verify → Critique → Results (PASS / FAIL / Unverified)
Parent Spec ──▶ Thin coordinator → fresh Worker per ticket → one Spec-end Evaluator
```

- **Progressive disclosure:** Always-on overhead is a 6-line rule plus 6 short skill descriptions. Spec orchestration, domain craft lenses (`ui`, `cli`, `api`, `library`/`systems`), and migration rules load only when triggered.
- **Reality over theory:** Compilation and typechecks alone never count as `PASS`. Every change runs project checks and exercises the real UI, CLI, API, or library boundary.
- **Fresh eyes:** On `standard` / `strict` rigor, critique runs in a fresh context (subagent when supported) so builder bias stays out of the verdict.
- **Zero lock-in:** Pure Markdown (`AGENTS.md`, `agentskills.io` `SKILL.md`) and shell scripts — plus an opt-in native Antigravity plugin with a `PreToolUse` hook for remote-action approvals and automatic shim injection.

## Benchmarks

### Prompt & Always-On Overhead *(measured on disk)*

| Surface | Before | After | Delta |
| --- | ---: | ---: | ---: |
| Always-on skill descriptions (6 skills) | 1,268 chars | 724 chars | **−42.9%** |
| Always-on workflow rule ([AGENTS.snippet.md](templates/.hstack/AGENTS.snippet.md)) | 931 B | 652 B | **−30.0%** |
| Everyday Mode A ([skills/hstack/SKILL.md](skills/hstack/SKILL.md)) | 10,464 B / 92 lines | 3,488 B / 30 lines | **−66.7%** |
| Onboarding ([skills/hstack-setup/SKILL.md](skills/hstack-setup/SKILL.md)) | 9,965 B / 63 lines | 5,037 B / 42 lines | **−49.5%** |
| All skills, references, and rule snippet combined | 40,650 B / 395 lines | 23,378 B / 216 lines | **−42.5%** |

*Before = repo `HEAD`; after = working tree with lazy references (`spec-mode.md`, `migrate-mattpocock.md`).*

### Runtime Log Compaction *(synthetic 100-test `pytest -v` fixture via live hook → shim)*

| Run | Raw Output | Compacted Output | Delta |
| --- | ---: | ---: | ---: |
| 100 passing | 105 lines / 5,727 B | 1 line / 98 B | **−98.3%** |
| 1 failing, 99 passing (`exit 1`) | 111 lines / 6,101 B | 10 lines / 582 B | **−90.5%** |

Sample compacted pass: `PASS pytest -v — 100 passed (22ms) [log: .../pytest-*.log]`. Failures preserve exit codes, full failure snippets, and the path to the raw log (`HSTACK_RAW=1` bypasses compaction).

## Quick start

```bash
npx skills add DevNoCXLIII/hstack -g
```

Use `-p` instead of `-g` for a project-local install. Then run **`hstack-setup`** once per repo — it inspects your stack, proposes `.hstack/config.yaml`, `AGENTS.md` rules, optional shims, and verifiers (waiting for your approval before writing), and auto-detects Antigravity to offer its opt-in plugin bundle without needing a separate clone.

<details>
<summary>Updates, shell installer, and Antigravity plugin</summary>

- **Update (`npx skills`):** `npx skills update -g` (or `-p`). If you already use Antigravity, re-run `hstack-setup` to enable or update the plugin (`--cleanup-loose` safely drops duplicate loose `hstack*` skills in copy mode).
- **Shell installer (no Node required):**
  ```bash
  ./scripts/install.sh --target all --global
  ./scripts/install.sh --target antigravity-plugin --global --mode symlink --shims
  ./scripts/install.sh --pull --update-all
  ```
- **Private SSH install:** `npx skills add git@github.com:DevNoCXLIII/hstack.git -g`
- **Antigravity plugin details:** Bundles `plugin.json`, root-level `hooks.json`, `rules/AGENTS.md`, `skills/`, and a zero-prompt-token `PreToolUse` hook that enforces approval (`force_ask`) on `git push` and mutating `gh pr` / `gh issue` commands (honoring `post_evidence: auto` for same-repo `gh issue comment`) and prepends installed shims to `PATH` automatically for bare shimmed commands.

</details>

## Skills

| Skill | Role |
| --- | --- |
| [hstack](skills/hstack/SKILL.md) | Full loop for edits, tickets (`#N`), or parent Specs (fresh worker per ticket, one Spec-end Evaluator) |
| [hstack-setup](skills/hstack-setup/SKILL.md) | Approval-gated repo onboarding, upgrades, shims, `mattpocock/skills` migration, and Antigravity plugin setup |
| [hstack-spec](skills/hstack-spec/SKILL.md) | Draft vertical-slice Specs and dependent tickets for GitHub or `.hstack/tickets/` |
| [hstack-align](skills/hstack-align/SKILL.md) | Read-only plain-language alignment and optional Acceptance Contract |
| [hstack-verify](skills/hstack-verify/SKILL.md) | Execute `.hstack/verifiers/` and live artifact checks; emit an honest **Results** report |
| [hstack-critique](skills/hstack-critique/SKILL.md) | Skeptical anti-slop review (`PASS` / `NEEDS FIX`) against active domain lenses |

## Configuration

No config is required to start. Drop [config.yaml](templates/.hstack/config.yaml) at `.hstack/config.yaml` (8 keys: `gate`, `rigor`, `surfaces`, `concurrency`, `tracker`, `post_evidence`, `models`, `verifiers`) or override inline: `hstack #42 gate=auto rigor=strict`. Project checks live under `.hstack/verifiers/` (examples in [templates/.hstack/verifiers/](templates/.hstack/verifiers/)).

## Contributing & Docs

Run `./scripts/validate-skills.sh` before submitting changes (see [AGENTS.md](AGENTS.md)).

[Philosophy](docs/PHILOSOPHY.md) · [Architecture](docs/ARCHITECTURE.md) · [Calibration](docs/CALIBRATION.md) · [MIT License](LICENSE)
