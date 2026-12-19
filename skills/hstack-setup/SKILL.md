---
name: hstack-setup
description: Onboard, upgrade, or migrate a repo (incl. mattpocock/skills) onto hstack (.hstack/config.yaml, AGENTS.md, shims, verifiers, labels).
---

# `hstack-setup` — Onboarding & Upgrade

## 1. Inspect (Read-Only)

- **Stack & checks:** Detect language/runtime, `surfaces` (`ui`, `cli`, `api`, `library`, `systems`), linters (`eslint`, `biome`, `oxlint`, `ruff`, `golangci-lint`, `clippy`), test/smoke commands, and matching shims (`cargo`, `bun`, `bunx`, `playwright`, `vitest`, `jest`, `pytest`, `go`, `tsc`, `vite`, `npm`, `pnpm`) in `.hstack/shims/bin` or `~/.hstack/shims/bin` (+ `PATH`).
- **Config & docs:** Check git remote, `gh auth status`, `.hstack/`, `AGENTS.md`/`CLAUDE.md` (if `CLAUDE.md` symlinks to `AGENTS.md`, edit resolved target once), and preserve `DESIGN.md`/`PRODUCT.md`. Compare existing `.hstack/config.yaml` against the 8 canonical keys (`gate`, `rigor`, `surfaces`, `concurrency`, `tracker`, `post_evidence`, `models`, `verifiers`).
- **Models:** Read host's enabled model/provider catalog (and quota check if exposed) for live `models:` options.
- **Antigravity check:** Detect `~/.gemini/config/`, `.agents/plugins/`, or `agy` on `PATH` (never `.agents/skills/` alone — shared across harnesses). Note whether `~/.gemini/config/plugins/hstack` or `.agents/plugins/hstack` already exists and whether loose `hstack*` dirs exist in `~/.gemini/config/skills/` or `.agents/skills/`.
- **Matt Pocock check:** If `docs/agents/`, Matt references, or Matt skill names appear in repo skill dirs / `.agents/skills.json` / `skills-lock.json`, read [references/migrate-mattpocock.md](references/migrate-mattpocock.md).

## 2. Propose Plan (Approval Gate)

Lead with **In My Own Words** + short **Acceptance Contract**. Stop for explicit approval before editing/deleting:

- **`.hstack/config.yaml`:** Canonical 8 keys (`gate: align`, `rigor: standard`, inferred `surfaces`, `concurrency: 1`, `tracker: github|local`, `post_evidence: prompt`, `models`, inferred `verifiers`). Upgrade mode: minimal diff preserving all custom values; stop without edits if current.
- **`models:` picker:** Show live enabled providers/models numbered alongside: (1) portable `worker: [inherit, fast]`, `critic: [cross-provider, inherit]` *(recommended)*, (2) `[inherit]` / `[inherit]`, (3) custom fallback list (note pinned IDs vary across teammates).
- **`AGENTS.md`:** Insert the snippet below (or patch in place, replacing obsolete Matt Pocock rules and preserving unrelated rules).
- **Optional extras:** Comment-ban lint rule (or `.hstack/verifiers/` script; exempt shebangs, license/SPDX, pragmas; offer all files vs. `git diff` lines); selective shims via `<skill-dir>/scripts/install-shims.sh --dest <repo> --tools <list> --update` (or `--global`, noting `PATH` + `.gitignore`); starter `.hstack/verifiers/`; `hstack:spec`/`hstack:ticket` labels (`tracker: github`); `npx impeccable detect <src-dir>` for `ui` repos (opt-in).
- **Antigravity plugin (only if detected & missing/outdated):** Offer opt-in install via `bash <skill-dir>/scripts/install-antigravity-plugin.sh --global` (or `--dest <repo>`; add `--update` on upgrades). Note it adds `rules/AGENTS.md` + `PreToolUse` remote-approval & auto-shim hook, so the repo `AGENTS.md` snippet can be skipped if the repo is Antigravity-only (avoids duplicate rules). Offer `--cleanup-loose` (copy mode only) to drop loose `hstack*` copies in `~/.gemini/config/skills/` or `.agents/skills/` only after checking the dir isn't a symlink or shared with other harnesses.
- **Migration (if detected):** Include only what [references/migrate-mattpocock.md](references/migrate-mattpocock.md) specifies.

## 3. Apply & Verify

1. Write approved `.hstack/config.yaml`, verifiers, linter config, `AGENTS.md`, and run approved `install-shims.sh` (`--tools`, `--update` on upgrades) and/or `install-antigravity-plugin.sh` (`--update` on upgrades).
2. Migrate useful prose before deleting approved `docs/agents/`, Matt skill dirs, or `.agents/skills.json` entries. Create GitHub labels if approved (warn on permission errors).
3. Parse `.hstack/config.yaml`, run linter/comment-ban, installed shims, plugin hook smoke check (if installed), and created verifiers end-to-end; confirm unrelated skills/docs intact. Report **Results** with paths, preserved state, proof, and gaps.

## Workflow snippet

```markdown
## Workflow (`hstack`)

- Route create/update/delete repo requests (incl. docs, tiny fixes, explain+edit) to `hstack` (fast path when eligible).
- Inquiries: read-only, skip loop, lead with **Answer** + citation + uncertainty. Reviews: **Findings**, highest impact first.
- Honor `.hstack/config.yaml`. Non-trivial edits: **In My Own Words** + outcomes, run `.hstack/verifiers/` + live checks, close with **Results** + proof + gaps.
- Parent Specs: fresh ticket contexts. Require approval for pushes, PRs, and issue changes (`post_evidence: auto` covers evidence comments only). Keep replies concise; omit empty sections; use tables only when clearer.
```
