---
name: hstack-spec
description: Shape an idea, rough prompt, or thread into a GitHub Spec issue and/or vertical-slice (tracer-bullet) Ticket issues formatted for teammates running hstack. Always gets human approval before creating or editing remote issues.
---

# `hstack-spec` — Specs & Vertical-Slice Tickets

Turn ambiguous ideas into crisp, cold-start-ready Specs and vertical-slice tickets so a whole team executes cleanly with `hstack`.

## 1. Setup & Tracker Mode

- Read `.hstack/config.yaml` if present (`tracker`, `surfaces`, `gate`).
- Default tracker is `github` via `gh` CLI (convention labels `hstack:spec` and `hstack:ticket`).
- Fall back cleanly to plain Markdown files in `.hstack/tickets/` whenever `tracker: local` is configured or `gh` is unavailable/unauthenticated (`spec-<slug>.md` with `Type: spec`, and `<NNN>-<slug>.md` for child tickets).

## 2. Explore Codebase First

- Before asking the user questions, inspect the repository (architecture, existing modules, routes/commands/APIs, tests, conventions).
- Answer every factual codebase question yourself from source files; **never** ask the human trivia you can read directly.

## 3. Resolve Material Decisions Only

- Interview the user concisely **only** for unresolved product, UX, scope, or architectural choices that materially affect the design or slicing.
- Skip unnecessary questions when intent is already clear; restate key resolved decisions and non-goals in plain English.

## 4. Slice Vertically (Tracer Bullets, Never Layers)

- **Reject horizontal layers:** Never split work into *"DB migrations"*, *"backend API"*, and *"wire UI"* tickets — isolated layers cannot be demoed or verified end-to-end.
- **Vertical slices:** Each ticket cuts thinly through every layer needed (data, logic, interface, tests) to deliver one complete, independently demoable and verifiable behavior.
- **Cold-start self-containment:** Size each ticket to fit comfortably inside one fresh agent or developer session without relying on chat history.
- Structure **Spec (`hstack:spec`)**:
  - **Goal & Problem (In Plain Words)**
  - **Resolved Decisions & Non-Goals**
  - **Shared Seams & Constraints** *(contracts, data boundaries, test seams)*
  - **Vertical-Slice Tickets** *(ordered list with dependencies)*
- Structure each **Ticket (`hstack:ticket`)**:
  - `Parent Spec:` `#<spec>` *(when part of a spec)*
  - `Blocked by:` `#<dep>` *(or `none`)*
  - `In Plain Words:` concise user/system goal and why it matters
  - `Acceptance Contract:` 2–6 observable end-to-end outcomes
  - `Edge States & Surfaces:` key non-happy paths + active craft lenses (`ui`, `cli`, `api`, `library`, `systems`)
  - `Verification Hint:` how to prove it runs cleanly (command, endpoint, UI flow)

## 5. Mandatory Approval Gate Before Publishing

- Present the complete draft Spec summary, proposed vertical-slice ticket breakdown, `Blocked by` dependency graph, and target tracker (`github` vs. `.hstack/tickets/`).
- **Stop and wait for explicit user approval** before running `gh issue create`, `gh issue edit`, or writing ticket files.

## 6. Publish & Link

- After approval, publish in deterministic order:
  1. Create the Parent Spec first (with a placeholder ticket list) so `#<spec>` exists.
  2. Create child tickets in dependency order referencing `Parent Spec: #<spec>` and real `Blocked by: #<dep>` IDs.
  3. Update the Parent Spec once with the created `#N` child links, applying `hstack:spec` / `hstack:ticket` labels gracefully where permitted.
- Output clickable issue URLs (or `.hstack/tickets/` file paths) and explicitly highlight which tickets are **ready** on the frontier vs. **blocked** so teammates can immediately run `hstack #<ticket>` or `hstack #<spec>`.
