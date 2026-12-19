# Matt Pocock Migration Guide (`mattpocock/skills`)

Load only when Step 1 detects `docs/agents/`, Matt references in `AGENTS.md`/`CLAUDE.md`, or Matt-origin repo skills.

## Detection Rules

- **Scaffold:** `docs/agents/{issue-tracker,triage,domain}.md` or `AGENTS.md`/`CLAUDE.md` referencing `setup-matt-pocock-skills`, `mattpocock/skills`, or `docs/agents/issue-tracker.md`.
- **Repo skill scan:** `.agents/skills/`, `.agent/skills/`, `_agents/skills/`, `_agent/skills/`, `.claude/skills/`, `.cursor/skills/`, `.codex/skills/`, `.opencode/skills/`, `.gemini/skills/`, `skills/`, `.agents/skills.json`, and `skills-lock.json`.
  - **Unambiguous names:** `setup-matt-pocock-skills`, `ask-matt`, `grill-me`, `grill-with-docs`, `grilling`, `write-a-prd`, `prd-to-issues`, `to-spec`, `to-tickets`, `implement-spec`, `improve-codebase-architecture`, `ubiquitous-language`, `to-questionnaire`, `writing-great-skills`, `wayfinder`, `wizard`.
  - **Generic names (provenance required):** `implement`, `tdd`, `code-review`, `codebase-design`, `diagnosing-bugs`, `domain-modeling`, `handoff`, `pr`, `prototype`, `research`, `retro`, `triage`, `teach` — flag **only** if `SKILL.md` or lockfile references `docs/agents/`, `setup-matt-pocock-skills`, `mattpocock`, `to-spec`, `to-tickets`, or `grill-me`.
  - **Never touch:** `hstack*`, unrelated repo skills, or global user-home skills (`~/.claude/skills/`, etc.) unless asked.

## Migration Plan & Apply

- Map tracker/verifier facts into `.hstack/config.yaml` (non-GitHub trackers such as GitLab/Linear → `tracker: local` with note).
- Preserve useful repo prose (e.g., `docs/agents/domain.md`) in `AGENTS.md` or `docs/` before deleting obsolete `docs/agents/` files.
- Leave in-flight Matt-style issues/labels untouched unless asked.
- List each matched skill path with 1-line provenance proof; deletion is opt-in and requires a clean git working tree (or advising commit/stage first). Delete only explicitly approved files/dirs and prune approved stale entries from `.agents/skills.json`.
