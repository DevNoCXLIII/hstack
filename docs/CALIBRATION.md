# Cross-Agent Dogfooding & Calibration Log

Empirical results from Phase 4 cross-agent testing and rubric calibration of `hstack`.

---

## 1. Harnesses & Models Tested Live

| Agent / Harness | Model | Scope Tested |
| :--- | :--- | :--- |
| **Codex** | `gpt-6.3-astra` | Cold-start read-only `hstack-critique` + `hstack-verify` + `cli.md` audit of `scripts/` and `templates/.hstack/verifiers/*.sh` |
| **Antigravity** | `claude-sonnet-5-5` | Critic rubric calibration on 3 planted failure fixtures + cold-start clarity audit of `hstack`, `hstack-spec`, and `hstack-setup` |
| **Antigravity** | `gemini-pro-orchestrator-neon` | Live `validate-skills.sh`, `install.sh` (copy, symlink, `--global`, `--init`, dry-run), `cli-check.sh`, and live HTTP server `api-check.sh` tests |

### Untested Harnesses & Scope (Honest Gaps)
- **Claude Code**, **Cursor**, and **OpenCode** CLIs/providers were disabled or unavailable in this environment and remain unverified externally.
- End-to-end live GitHub Issue/PR cycles (`gh issue create`, multi-human claiming checks across active repos) and non-Linux OS portability (`macOS` / BSD `cp`/`rm`) are not yet tested in live team repos.

---

## 2. Calibration Results

### Planted Failure Fixtures (`claude-sonnet-5-5`)
1. **UI Fixture (`MetricsPanel`):** Flagged **`NEEDS FIX`** — caught generic purple-gradient card-in-card template clutter, layout-shifting loading div, missing empty/error/overflow/narrow-viewport handling, missing button disabled/focus states, and `any` prop typing.
2. **API Fixture (`POST /orders`):** Flagged **`NEEDS FIX`** — caught `200 OK` wrapping `{ ok: false }`, raw `err.stack` leakage, missing input validation/auth, missing idempotency key, and storage model exposure.
3. **False-Done Worker Report (`tsc --noEmit` only):** Flagged **`NEEDS FIX`**, while surfacing a real rubric blind spot: `hstack-critique` relied on `hstack` Phase 3 rather than explicitly banning unverified worker self-`PASS` claims on its own.

### Cold-Start Script Critique (`codex / gpt-6.3-astra`)
Running `hstack-critique` + `cli.md` cold against our own Phase 3 deliverables caught **4 blockers** and **3 polish gaps** that had passed initial self-checks:
- `install.sh --target ./skills --force` deleted the source skill because literal string matching missed equivalent relative paths (`-ef` inode check needed).
- `install.sh --init --force` could write through an existing `config.yaml` symlink or write inside a `config.yaml/` directory.
- `validate-skills.sh` allowed non-string YAML frontmatter (`description: [one, two]`), printed `SKILL OK:` on failing skills, and crashed on invalid UTF-8 instead of emitting `--json` errors.
- `api-check.sh` silently reported `API PASS` on JSON responses if neither `python3` nor `jq` was installed, and both `api-check.sh` / `cli-check.sh` mishandled `--help` or silent `/bin/false` failures.

---

## 3. Concrete Calibrations Applied

- **Scripts & Verifiers:** Hardened [install.sh](../scripts/install.sh) with canonical path / inode checks (`-ef`) and destination type validation; hardened [validate-skills.sh](../scripts/validate-skills.sh) with strict string type checks, `SKILL FAIL` reporting, and UTF-8 error capture; updated [api-check.sh](../templates/.hstack/verifiers/api-check.sh) and [cli-check.sh](../templates/.hstack/verifiers/cli-check.sh) to handle `--help` early, fail loudly without silent passes, and fail when no JSON validator exists.
- **Critique & Verify Rubrics:** Added explicit Blocker vs. Craft Polish thresholds (explicitly classifying self-declared `PASS` without runtime proof, destructive overwrites, and security leaks as Blockers) and report-folding rules in [hstack-critique](../skills/hstack-critique/SKILL.md); clarified absent-config defaults and verifier discovery in [hstack-verify](../skills/hstack-verify/SKILL.md); added side-effect isolation (`mktemp -d`, fake `HOME`) first in [cli.md](../skills/hstack/references/cli.md).
- **Spec, Setup & Coordinator:** Standardized `.hstack/tickets/` naming (`spec-<slug>.md`, `<NNN>-<slug>.md`) and deterministic Parent-Spec-first publishing in [hstack-spec](../skills/hstack-spec/SKILL.md); added retry cap (2 retries), `concurrency` fallback, `rigor: fast` skip, and single-agent completion handoff in [hstack](../skills/hstack/SKILL.md); protected `hstack*` skills, symlinked `CLAUDE.md`, non-GitHub Matt trackers, and clean-tree preconditions in [hstack-setup](../skills/hstack-setup/SKILL.md).
