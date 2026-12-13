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

## Output Shape

```markdown
### In My Own Words
- **Goal:** What needs to be true when this succeeds and why it matters.
- **Problem & Context:** The root issue or constraint observed in the codebase/request.
- **Assumptions & Non-Goals:** Explicit working assumptions and what is deliberately out of scope.
- **Open Questions:** Only material ambiguities that would change the design or outcome. *(Omit this line if none.)*
```

### When Proceeding Toward Implementation
Append a concise **Acceptance Contract** when the user intends to build next (omit when invoked purely to verify comprehension of a rough idea, spec, or bug thread):

```markdown
### Acceptance Contract
- **Outcomes:** 2–5 testable, observable user/caller behaviors.
- **Edge States:** Key non-happy paths to handle (empty, error, invalid input, narrow width, retries, bounds).
- **Active Surfaces:** Relevant craft lenses (`ui`, `cli`, `api`, `library`, `systems`).
```

End by asking the user to confirm alignment or correct any assumption before any build step begins.
