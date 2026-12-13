# UI Verification Checklist

Copy to `.hstack/verifiers/ui-checklist.md` and adapt routes/flows for your app.

## Core User Flows
- [ ] Boot the running app and complete each primary flow end-to-end (real clicks, inputs, and navigation).
- [ ] Confirm state changes persist or reconcile cleanly after reload where expected.

## Six-State Integrity Matrix
- [ ] **Empty:** Clear guidance and next action; never a blank void.
- [ ] **Loading:** Calm pending indicator without layout jump or duplicate submits.
- [ ] **Populated:** Clear 2-second hierarchy; spacing and typography structure content without noise.
- [ ] **Error:** Plain-language explanation and recovery path; zero raw stack traces.
- [ ] **Overflow:** Long titles, numbers, and lists wrap or truncate cleanly without clipping.
- [ ] **Narrow viewport:** Clean layout at mobile/narrow widths with zero unintended horizontal scroll.

## Ergonomics & Runtime Health
- [ ] Keyboard navigation (`Tab`, `Shift+Tab`, `Enter`, `Escape`) and visible focus rings work across interactive controls.
- [ ] Browser console and network inspector show zero unhandled exceptions or unexpected 5xx failures.

## Optional Deterministic Anti-Slop Check
- [ ] *(Optional for web UIs)* Run `npx impeccable detect src/` if installed in your project.
