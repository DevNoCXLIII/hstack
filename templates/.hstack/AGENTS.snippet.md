## Workflow (`hstack`)

- Use `hstack` skills as the team's shared engineering loop (`hstack`, `hstack-setup`, `hstack-spec`, `hstack-align`, `hstack-verify`, `hstack-critique`).
- Respect `.hstack/config.yaml` (if present) and run `.hstack/verifiers/` before claiming any change is done.
- For non-trivial changes, align in plain words first, verify against the running artifact (never compilation alone), and report concrete observed evidence plus any unverified gaps.
- For parent Specs (`#N`), coordinate vertically sliced child tickets in fresh subagent contexts rather than accumulating multiple tickets in one session.
- Never push branches, open PRs, or post/close GitHub issues without explicit approval (unless `post_evidence: auto`).
- Keep responses concise and high-signal: direct answers, short bullets, concrete file/command evidence, zero filler or throat-clearing.
