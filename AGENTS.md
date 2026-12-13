# hstack

An agent-agnostic, minimal-steering, high-trust verification and craft loop for all software. Read [docs/PHILOSOPHY.md](docs/PHILOSOPHY.md) and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) before changing skills, templates, or docs.

## Invariants

- **`agentskills.io` compliance:** Every directory under `skills/<name>/` must contain `SKILL.md` with YAML frontmatter where `name` matches `<name>` (`<= 64` chars, lowercase `[a-z0-9-]`) and `description` is concise (`<= 1024` chars) with clear triggers.
- **Agent-agnostic & lean:** Zero vendor-specific tool/API names, zero proprietary runtimes, and zero hardcoded UI style clichés (fonts, hex palettes, CSS frameworks).
- **Single config truth:** Keep the 8-key `.hstack/config.yaml` schema (`gate`, `rigor`, `surfaces`, `concurrency`, `tracker`, `post_evidence`, `models`, `verifiers`) identical across [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [templates/.hstack/config.yaml](templates/.hstack/config.yaml), and `skills/`.
- **Single source for lenses:** Domain craft lenses live in `skills/hstack/references/` (`ui.md`, `cli.md`, `api.md`, `systems.md`) and are loaded only when relevant.

## Verification

Before declaring any change in this repository done:
1. Run `./scripts/validate-skills.sh` to verify `agentskills.io` frontmatter, line budgets, relative links, zero vendor-locked APIs or stale keys, and 8-key config parity.
2. Run `bash -n` on any modified `.sh` scripts under `scripts/` or `templates/.hstack/verifiers/` and test CLI changes end-to-end.
