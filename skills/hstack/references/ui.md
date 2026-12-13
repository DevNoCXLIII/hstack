# Craft Lens: User Interfaces & Apps (Web, Desktop, Mobile)

Evaluate observable quality and user feel — never prescribe a specific font, color hex, or UI framework.

## Craft Bar

- **2-second visual hierarchy:** A first glance reveals one clear focal point. Typography scale, weight contrast, and whitespace create structure before borders or container cards do.
- **Subtractive clarity & defaults:** Remove unnecessary chrome, redundant labels, and decorative noise. Keep the primary path obvious; disclose secondary controls progressively.
- **Complete state integrity:** Every view intentionally handles all six states:
  1. `empty` (clear onboarding/next step, never a blank void)
  2. `loading` (calm, non-jumping indicator preserving layout)
  3. `populated` (balanced density, clear alignment)
  4. `error` (human explanation + concrete recovery action, never raw stack traces)
  5. `overflow` (long names, numbers, and lists wrap or truncate cleanly without clipping)
  6. `narrow viewport` (responsive layout without horizontal overflow or crushed targets)
- **Affordances & immediate feedback:** Interactive controls look clickable/focusable, expose distinct hover, focus-visible, active, and disabled states, and acknowledge actions immediately without dead clicks.
- **Purposeful, interruptible motion:** Animations clarify state transitions and remain crisp and interruptible; never add artificial delays to frequent actions or keyboard shortcuts.
- **Intentional coherence & honesty:** The product reads as one unified system tailored to its domain — not raw unstyled components or generic template clutter — with crisp human copy, full keyboard operability, accessible contrast, and zero dark patterns.

## Verification Protocol

- **When UI/browser automation is available:** Boot or open the running app, drive key user flows end-to-end (clicks, form submissions, keyboard navigation), trigger empty/error/loading/overflow states, resize to desktop and narrow/mobile widths, and inspect console/runtime errors plus visual alignment.
- **When terminal-only (no visual runner):** Run DOM, component, accessibility, and build/render tests directly; inspect computed layout/state logic where testable; and explicitly report visual/layout inspection under **Unverified / Gaps** rather than claiming visual sign-off.
