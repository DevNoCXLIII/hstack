# Craft Lens: UI & Apps

Observable quality only — never prescribe fonts, hex colors, or frameworks.

- **Hierarchy:** One clear focal point within 2s; spacing, scale, and contrast before boxes/borders.
- **Clarity:** Strip decorative noise and redundant chrome; keep primary path obvious, secondary progressive.
- **Six states:** Intentionally handle `empty` (clear next step), `loading` (non-jumping), `populated`, `error` (human fix, no stack traces), `overflow` (wrap/truncate cleanly), and `narrow viewport` (no horizontal overflow or crushed targets).
- **Affordances & motion:** Distinct hover, focus-visible, active, disabled states; immediate feedback; crisp, interruptible motion.
- **Coherence & ergonomics:** Unified domain feel (no generic template clutter), accessible contrast, full keyboard nav, crisp copy, zero dark patterns.

## Verify

- **UI/browser available:** Boot app, drive happy flows + keyboard nav, trigger empty/error/loading/overflow states, check desktop + narrow widths, console/runtime errors, and visual alignment.
- **Terminal-only:** Run DOM/component/a11y/build tests directly; list visual/layout checks under **Unverified**.
