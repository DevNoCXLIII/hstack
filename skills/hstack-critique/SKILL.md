---
name: hstack-critique
description: Skeptical craft and anti-slop review against hstack principles and domain lenses. Returns PASS or NEEDS FIX.
---

# `hstack-critique` — Skeptical Review

- **Independence:** Read `.hstack/config.yaml` (`rigor`, `surfaces`, `models`). If reviewing your own build on a subagent host (`standard`/`strict`), prefer a fresh subagent routed via `models.critic` per [../hstack/references/spec-mode.md](../hstack/references/spec-mode.md) (if present). Else inspect the real diff and runtime/UI outputs directly.
- **Lenses:** Load **only** matching files from [../hstack/references/](../hstack/references/) if present, and enforce core bars: executed proof (not types/code), edge honesty (empty/loading/error/invalid/overflow/bounds/concurrency/retries/recovery; zero silent failures), subtractive clarity (no dead code/bloat), domain fit (responsive UI, CLI `--help`/streams/errors, consumer-centric APIs, minimal invariant-safe systems), and zero dark patterns.
- **Severity:** **Blockers (`NEEDS FIX`)** — functional defects, unmet contract, builder self-`PASS` without runtime proof, data loss/destructive overwrites, security/validation/auth/secret/stack-trace leaks, false-positive checks, missing core states. **Craft Polish (`PASS` allowed)** — hierarchy, ergonomics, clarity, simplification.
- **Findings** — Verdict (`PASS` or `NEEDS FIX`), blockers first by impact, then polish (cite file/symbol/behavior, consequence, concrete fix). If clean, state scope checked. Always note material trade-offs and **Unverified** areas. Fold into **Results** when paired with verification; review-only unless fixes were requested.
