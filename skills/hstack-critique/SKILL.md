---
name: hstack-critique
description: Skeptical, anti-self-praise craft review against hstack principles and relevant domain lenses. Surfaces false-done gaps, slop, missing edge states, and UX/API friction with a PASS or NEEDS FIX verdict.
---

# `hstack-critique` — Skeptical Craft & Anti-Slop Review

Evaluate work like an uncompromising user and senior reviewer — never grade your own build gently.

## 1. Posture & Independence

- Read `.hstack/config.yaml` (`rigor`, `surfaces`, `models`) if present.
- If critiquing code you just built in a subagent-capable harness (especially under `rigor: standard` or `strict`), prefer running this review inside a **fresh-context subagent** so builder confirmation bias does not leak into the grade. When delegating, honor `models.critic` (single value or ordered fallback list): check host quota if exposed, advance to the next configured fallback on rate-limit/quota/capacity errors (noting the switch), fall back cleanly from portable hints (`inherit`, `fast`, `strong`, `cross-provider`) when unsupported, and stop to ask if every configured entry is unavailable or exhausted without substituting an unlisted model.
- Otherwise, adopt a strict external-reviewer mindset: inspect the real diff **and** actual runtime output/UI states directly rather than trusting earlier summaries.

## 2. Load Only Relevant Craft Lenses

- Determine active `surfaces` (`ui`, `cli`, `api`, `library`, `systems`).
- If sibling lens files exist at [../hstack/references/](../hstack/references/), read **only** matching lens file(s). Also enforce the core universal bar below so the review stays solid standalone:
  - **Reality over theory:** Was every claimed behavior actually executed, or assumed from code/types?
  - **Edge honesty:** Empty, loading, error, invalid input, overflow/bounds, concurrency/retries, and undo/recovery — zero silent failures or swallowed errors.
  - **Subtractive clarity & defaults:** Obvious default path, clean hierarchy, zero unrequested abstractions, dead code, or cosmetic clutter.
  - **Domain fit:** Responsive UI without template clichés (`ui`); clear `--help`, streams, and actionable errors (`cli`); consumer-centric contracts and honest status codes (`api`); minimal hard-to-misuse surface, explicit invariants, and bounded resources (`systems`).
  - **Earned retention:** Zero dark patterns, nagging, or destructive surprises.

## 3. Severity & Verdict Calibration

- **Blockers (always `NEEDS FIX`):** functional defects, unmet contract criteria, **self-declared `PASS` from a builder/worker without runtime evidence**, unintended data loss or destructive overwrites, security/boundary leaks (missing validation/auth, secret or stack-trace exposure), false-positive checks, or missing core states.
- **Craft Polish (`PASS` allowed when zero Blockers):** hierarchy, ergonomics, error clarity, or simplification improvements.

## 4. Report Format

Be concrete — cite exact file paths, symbols, commands, or observed runtime states. Omit empty sections. When paired with `hstack-verify`, fold Critique findings (`Critic Notes` + verdict) into the Evidence Report instead of duplicating report blocks.

```markdown
### Critique (`PASS` | `NEEDS FIX`)
- **Blockers:** `<defects, unmet contract criteria, false-done claims, missing edge states, or silent failure paths>`
- **Craft Polish:** `<high-value improvements to hierarchy, ergonomics, error clarity, or code simplicity>`
- **Intentional Trade-offs:** `<accepted constraints or scope boundaries that do not block shipping>`
```
