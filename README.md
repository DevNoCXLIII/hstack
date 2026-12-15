<img src="assets/icon.svg" width="64" height="64" alt="Heuristra">

# hstack

**Save tokens on noisy logs and time on repeated checks.** Six portable skills help coding agents verify changes against running software and report what passed, failed, or went untested.

## Why hstack exists

Modern coding models can choose their own tools and implementation strategy. Steering every step with dozens of rigid playbooks eats up context and leaves less room for judgment. An agent can follow every instruction, get a green build, and still ship a broken checkout.

**Set the bar for quality. Let the model choose how to reach it.** With hstack, you agree on what success looks like. The agent then has to show that the running software meets that standard, including when things go wrong.

## Where you save

- **Tokens** — Agents load only the review guidance relevant to the task. Optional shell shims condense build and test output. In a sample run of 100 passing Rust tests, the agent saw **1 summary line instead of 108 lines**. The full log stayed on disk.
- **Time** — Questions skip the build loop. A typo gets a targeted check. With subagents at default settings, a five-ticket spec gets five focused checks and **one full end-to-end run** after integration. Failures trigger targeted rechecks.

## Get started

Install globally, or replace `-g` with `-p` for the current project.

```bash
npx skills add DevNoCXLIII/hstack -g
```

Run **`hstack-setup`** in your agent once per repo. Review the proposed [AGENTS.md rules](templates/.hstack/AGENTS.snippet.md), settings, and checks before it writes anything. Run setup again to upgrade existing rules. You can also invoke `hstack` directly without configuration.

<details>
<summary>Updates, private access, and offline installation</summary>

Update with `npx skills update -g` (use `-p` for a project install). For private access over SSH, use `npx skills add git@github.com:DevNoCXLIII/hstack.git -g`.

From a local clone, the [shell installer](scripts/install.sh) works without Node. Choose a global or project install, then run `hstack-setup` for repo rules.

```bash
./scripts/install.sh --target all --global
./scripts/install.sh --target agents --dest /path/to/repo
```

Use `./scripts/install.sh --pull --update-all` to refresh recorded installs while preserving project config. Add `--dry-run` to preview.

</details>

## Ask in plain language

After setup, agents that read `AGENTS.md` route requests by intent. No skill prefix is needed.

| Prompt | What happens |
| --- | --- |
| “Where is the default gate set?” | **Answer** gives the default and points to the source. No edits. |
| “How would I remove this flag?” | **Answer** explains the steps and risks. The flag stays in place. |
| “Remove this flag and update the help text.” | **In My Own Words** gives the goal and testable outcomes. **Results** reports the changes, checks, and gaps. |
| “Review the installer for data loss.” | **Findings** lists risks by impact, with evidence and suggested fixes. |

Every create, update, or delete request goes through [hstack](skills/hstack/SKILL.md). For non-trivial changes, the default loop is **Align → Build → Verify → Critique**, with a pause after alignment.

## Choose a skill

| Skill | Use it to |
| --- | --- |
| [hstack](skills/hstack/SKILL.md) | Implement a request or ticket (`hstack #42`). For a parent spec, work through tickets in dependency order with fresh context per ticket. |
| [hstack-setup](skills/hstack-setup/SKILL.md) | Set up, migrate, or upgrade a repo with approval. |
| [hstack-spec](skills/hstack-spec/SKILL.md) | Draft independently testable tickets and dependencies. Approve before publishing to GitHub or writing local Markdown. |
| [hstack-align](skills/hstack-align/SKILL.md) | Check understanding and scope without edits. |
| [hstack-verify](skills/hstack-verify/SKILL.md) | Test existing work and get observed evidence for each outcome. |
| [hstack-critique](skills/hstack-critique/SKILL.md) | Review behavior and usability for blockers and improvements. |

## Customize a run

Override defaults inline, for example `hstack #42 gate=auto rigor=strict`. The [optional config](templates/.hstack/config.yaml) controls approval gates, verification depth, surfaces, concurrency, tracking, evidence posting, models, and [project checks](templates/.hstack/verifiers/).

Enable shell shims during `hstack-setup`. They preserve exit codes and show failure details. Use `HSTACK_RAW=1` for raw output.

## Contributing

Read the [repo rules](AGENTS.md) and run `./scripts/validate-skills.sh` before submitting changes.

[Design principles](docs/PHILOSOPHY.md) · [Workflow and configuration](docs/ARCHITECTURE.md) · [Calibration results and testing gaps](docs/CALIBRATION.md)
