## Workflow (`hstack`)

- Route every request to create, update, or delete repo content through `hstack`, including docs, tiny fixes, and questions that also request edits. Use its fast path when eligible.
- For inquiries, stay read-only and skip the build loop. Lead with **Answer**, cite the relevant file or symbol, and flag uncertainty. For reviews, use **Findings** with the highest-impact issue first.
- Follow `.hstack/config.yaml` when present. For non-trivial changes, start with **In My Own Words** and testable outcomes. Run project checks in `.hstack/verifiers/` and exercise the changed behavior. Close with **Results**, observed evidence, and any gaps.
- Coordinate parent Specs in fresh ticket contexts. Require approval for pushes, PRs, and issue changes. `post_evidence: auto` covers evidence comments only.
- Keep replies short. Omit empty sections and use tables for comparisons or multiple checks when helpful.
