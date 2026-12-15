---
name: hstack-setup
description: Onboard or upgrade a repository on hstack (.hstack/config.yaml, AGENTS.md, starter verifiers, GitHub labels) and safely detect and migrate away from mattpocock/skills setups or repo skills (leaving other skills untouched).
---

# `hstack-setup` — Repository Onboarding & Migration

Set up `hstack` cleanly once per repository and safely replace any `mattpocock/skills` scaffolding with explicit user approval.

## 1. Inspect Repository (Read-Only)

Gather facts before proposing any file edits or deletions:

- **Stack, linters, shims & verifiers:** Infer project language/runtime, active `surfaces` (`ui`, `cli`, `api`, `library`, `systems`), existing linter/formatter setups (`eslint`, `biome`, `oxlint`, `ruff`, `golangci-lint`, `clippy`, etc.), test/smoke commands, and matching transparent shell shims from the bundled set (`cargo`, `bun`, `bunx`, `playwright`, `vitest`, `jest`, `pytest`, `go`, `tsc`, `vite`, `npm`, `pnpm`). Check whether those shims are already installed in `.hstack/shims/bin` or `~/.hstack/shims/bin` (and whether they are on `PATH`).
- **Tracker & existing config:** Check git remote and `gh auth status` (`tracker: github` vs. `local`), any existing `.hstack/` directory, `AGENTS.md` / `CLAUDE.md` (note if `CLAUDE.md` is a symlink to `AGENTS.md` so edits apply once to the resolved target without breaking the link), and any existing design context files (`DESIGN.md`, `PRODUCT.md` — always preserve untouched). If `.hstack/config.yaml` already exists, compare it against the canonical 8 keys (`gate`, `rigor`, `surfaces`, `concurrency`, `tracker`, `post_evidence`, `models`, `verifiers`) and current `AGENTS.md` snippet expectations to detect missing keys or stale defaults.
- **Host routing capabilities:** Inspect the host's model/provider catalog (and any sanctioned usage/quota check if exposed) to gather live **enabled** providers and models so `models:` recommendations match real availability.
- **Detect Matt Pocock setup (`mattpocock/skills`):**
  - Check for `docs/agents/` scaffolding (`docs/agents/issue-tracker.md`, `docs/agents/triage.md`, `docs/agents/domain.md`) and `AGENTS.md` / `CLAUDE.md` instructions referencing `setup-matt-pocock-skills`, `mattpocock/skills`, or `docs/agents/issue-tracker.md`.
- **Detect Matt Pocock repo skills (strict provenance check):**
  - Scan repo-local skill directories (`.agents/skills/`, `.claude/skills/`, `.cursor/skills/`, `.codex/skills/`, `.opencode/skills/`, `.gemini/skills/`, `skills/`) and skill lockfiles/manifests (`skills-lock.json`, etc.).
  - **Unambiguous names:** `setup-matt-pocock-skills`, `ask-matt`, `grill-me`, `grill-with-docs`, `grilling`, `write-a-prd`, `prd-to-issues`, `to-spec`, `to-tickets`, `implement-spec`, `improve-codebase-architecture`, `ubiquitous-language`, `to-questionnaire`, `writing-great-skills`, `wayfinder`, `wizard`.
  - **Generic names requiring provenance check:** `implement`, `tdd`, `code-review`, `codebase-design`, `diagnosing-bugs`, `domain-modeling`, `handoff`, `pr`, `prototype`, `research`, `retro`, `triage`, `teach` — flag **only** when their `SKILL.md` or lockfile explicitly shows `mattpocock/skills` origin (references `docs/agents/`, `setup-matt-pocock-skills`, `mattpocock`, `to-spec`, `to-tickets`, or `grill-me`).
  - **Leave all other skills untouched:** Never flag `hstack*` skills or unrelated third-party, framework, or custom team skills. Global user-home skills (`~/.claude/skills/`, etc.) are out of scope unless explicitly requested.

## 2. Present Setup & Migration Plan (Mandatory Approval Gate)

Start with **In My Own Words** for the goal and material assumptions. Give the proposed changes and checks as a short **Acceptance Contract**. Use bullets or a table for choices. Stop and wait for explicit user approval before writing, editing, or deleting anything:

- **Proposed `.hstack/config.yaml`:** Use the canonical 8 keys pre-filled from the repo:
  - `gate: align`, `rigor: standard`, inferred `surfaces`, `concurrency: 1`, `tracker` (`github` | `local`), `post_evidence: prompt`, `models`, and inferred `verifiers`.
- **Proposed `models:` setup:** Whenever the host reports enabled providers/models, **display them as a clear numbered picker** so the user explicitly chooses primary + optional fallback order for `worker` and `critic` (for quota/rate-limit resilience). Offer three starting profiles alongside the picker:
  1. **Portable team defaults *(recommended)*:** `worker: [inherit, fast]`, `critic: [cross-provider, inherit]` (uses a different enabled provider/model family for Critique when supported; falls back cleanly to `inherit` on single-provider hosts).
  2. **Same model everywhere:** `worker: [inherit]`, `critic: [inherit]`.
  3. **Custom ordered fallback list** from discovered `<provider/model>` options (e.g., `[providerA/modelX, providerB/modelY, inherit]`), noting pinned IDs may differ across teammates' harnesses.
- **Proposed `AGENTS.md` update** — Show the workflow snippet below for new installs. For upgrades, patch the existing block in place. Replace obsolete Matt Pocock instructions and preserve unrelated rules.
- **Optional comment-banning lint rule:** Offer banning non-directive code comments via the repo's detected linter (e.g., an ESLint comment-ban rule in flat/legacy config, or language-native equivalent; if the repo's linter lacks comment-banning support, offer a lightweight script under `.hstack/verifiers/` wired into `verifiers:`). Always exempt required directives (shebangs, license/SPDX headers, compiler/type/linter pragmas) and ask whether to enforce across **all source files** or **changed lines only** (`git diff`) for legacy repos.
- **Transparent shell shims (recommended for noisy test/build tools):** If matching shims for the detected stack are not yet installed in `.hstack/shims/bin` or `~/.hstack/shims/bin` (or need upgrading), propose installing only the repo's needed tools via the bundled `scripts/install-shims.sh` (located next to this `SKILL.md`): e.g. `bash <skill-dir>/scripts/install-shims.sh --dest <repo> --tools <detected-list> --update` (or `--global` if the user prefers shared `~/.hstack/shims`), plus adding `.hstack/shims/bin` (or `~/.hstack/shims/bin`) to `PATH` and noting `.hstack/shims/` in `.gitignore` if repo-local.
- **Optional extras:** Propose a starter `.hstack/verifiers/` script if missing, creating `hstack:spec` / `hstack:ticket` GitHub labels via `gh` when `tracker: github`, and — for web-UI repos (`ui` surface) — optionally adding `npx impeccable detect <src-dir>` to `verifiers:` for deterministic anti-slop checks (opt-in, never required).
- **If existing `hstack` setup detected (Upgrade Mode):** Show a minimal diff of only missing or outdated `.hstack/config.yaml` keys, updated `AGENTS.md` snippet lines, or newly available optional verifiers. Preserve all existing custom values (`gate`, `rigor`, `surfaces`, `concurrency`, `tracker`, `post_evidence`, `models`, `verifiers`) and unrelated `AGENTS.md` rules — never reset or clobber them. If everything is already current, say so concisely and stop without editing files.
- **If Matt Pocock setup detected:** Show which tracker/verifier facts migrate into `.hstack/config.yaml` (mapping non-GitHub trackers such as GitLab/Linear to `tracker: local` with an honest note), how valuable repo-specific domain prose (e.g., from `docs/agents/domain.md`) is preserved in `AGENTS.md` or `docs/` rather than silently dropped, and offer to remove obsolete `docs/agents/` scaffolding files. Leave existing in-flight Matt-style issues and labels untouched unless asked.
- **If Matt Pocock repo skills detected:** List each exact matched path with a 1-line provenance proof and **offer to remove them** (opt-in only; confirm all other repo skills stay untouched). Require a clean git working tree (or advise staging/committing first) before deleting detected files so removal stays cleanly reversible.

## 3. Apply Approved Changes & Verify

Execute only what the user approved:

1. Create/update `.hstack/config.yaml` (with the approved `models:` block), any approved `.hstack/verifiers/` script, linter config (or comment-ban verifier) if approved, and `AGENTS.md`.
2. If shims were approved, run the bundled `scripts/install-shims.sh` with only the approved `--tools` (using `--update` when upgrading) and confirm the installed shim binaries are executable.
3. Migrate useful Matt Pocock prose/settings first, then delete only the explicitly approved `docs/agents/` files and Matt skill directories.
4. Optionally create `hstack:spec` and `hstack:ticket` GitHub labels if approved (warn without failing if repo permissions forbid).
5. **Verify:** Parse `.hstack/config.yaml` cleanly, run the linter/comment-ban check, installed shims (if any), and any created verifier script end-to-end, confirm unrelated skills and docs remain intact, and report **Results** with affected paths, what was preserved, observed checks, and any gaps.

## Workflow snippet

```markdown
## Workflow (`hstack`)

- Route every request to create, update, or delete repo content through `hstack`, including docs, tiny fixes, and questions that also request edits. Use its fast path when eligible.
- For inquiries, stay read-only and skip the build loop. Lead with **Answer**, cite the relevant file or symbol, and flag uncertainty. For reviews, use **Findings** with the highest-impact issue first.
- Follow `.hstack/config.yaml` when present. For non-trivial changes, start with **In My Own Words** and testable outcomes. Run project checks in `.hstack/verifiers/` and exercise the changed behavior. Close with **Results**, observed evidence, and any gaps.
- Coordinate parent Specs in fresh ticket contexts. Require approval for pushes, PRs, and issue changes. `post_evidence: auto` covers evidence comments only.
- Keep replies short. Omit empty sections and use tables for comparisons or multiple checks when helpful.
```
