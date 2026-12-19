## Workflow (`hstack`)

- Route create/update/delete repo requests (incl. docs, tiny fixes, explain+edit) to `hstack` (fast path when eligible).
- Inquiries: read-only, skip loop, lead with **Answer** + citation + uncertainty. Reviews: **Findings**, highest impact first.
- Honor `.hstack/config.yaml`. Non-trivial edits: **In My Own Words** + outcomes, run `.hstack/verifiers/` + live checks, close with **Results** + proof + gaps.
- Parent Specs: fresh ticket contexts. Require approval for pushes, PRs, and issue changes (`post_evidence: auto` covers evidence comments only). Keep replies concise; omit empty sections; use tables only when clearer.
