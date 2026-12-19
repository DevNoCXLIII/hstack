---
name: hstack-verify
description: Execute project verifiers and live runtime/UI/CLI/API/library checks; emit an honest Evidence Report.
---

# `hstack-verify` — Reality-First Verification

1. **Scope:** Read `.hstack/config.yaml` (defaults: `rigor: standard`, `surfaces: auto`, `tracker: github`, `post_evidence: prompt`) + inline overrides. For `#N`, load via `gh` or `.hstack/tickets/` (`Acceptance Contract`, `Edge States`, `Verification Hint`); else inspect `git diff` + conversation criteria. Load **only** matching lenses from [../hstack/references/](../hstack/references/) if present.
2. **Execute (never compile alone):**
   - Run every configured `verifiers` script/spec. If omitted, check `.hstack/verifiers/` and log argument-dependent or unconfigured scripts as **Unverified**.
   - Run tests **and** exercise the live artifact (UI, CLI binary, HTTP, or library bounds; never extrapolate unit tests into live claims), scaled by `rigor`: `fast` (tests + happy smoke), `standard` (Contract + empty/error/invalid/concurrency/retries/narrow edges), `strict` (adversarial + repeated/failure-path + zero silent assumptions).
3. **Results** — Lead with verified scope/outcome, then bullet/table (`PASS`/`FAIL` + observed output/exit code/status/UI state + edge outcomes). Mark skipped/blocked **Unverified** with why. Fold in critique verdict/findings/fixes/trade-offs. Honor `post_evidence` (`prompt`/`never`/`auto`) before commenting on GitHub.
