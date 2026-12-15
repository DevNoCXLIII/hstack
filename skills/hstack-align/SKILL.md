---
name: hstack-align
description: Read-only "in your own words" alignment checkpoint. Restates goal, problem, assumptions, non-goals, and optional Acceptance Contract before touching code—never modifies files.
---

# `hstack-align` — Plain-Language Alignment

Verify you and the user share the exact same mental model before writing a single line of code.

## Strict Constraints

- **Read-only:** Do **not** edit files, create tickets, or run mutating commands.
- **No parroting:** Never copy or lightly reword the user's prompt verbatim. Synthesize the underlying intent in clear, direct prose.
- **Check reality first:** Briefly inspect referenced files or GitHub issue `#N` (when mentioned) so assumptions match the actual codebase rather than guesses.

## Reply format

**In My Own Words** — State the outcome and why it matters in one or two sentences. Include relevant context, material assumptions, and non-goals only where they affect scope. Ask only questions that could change the outcome.

**Acceptance Contract** — Include this only when preparing to build. List observable outcomes, key edge cases, and affected surfaces in short bullets. Use a table if it makes comparisons clearer.

Omit empty fields. Invite confirmation or corrections and stop without editing.
