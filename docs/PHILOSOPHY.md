# The `hstack` Philosophy

> **Constrain the bar (outcomes, taste, evidence); leave the path free.**

---

## 1. Why `hstack` Exists

Frontier coding models rarely fail because they lack syntax knowledge or step-by-step instructions. They fail because they optimize for what is cheap to claim — *"the diff looks plausible, types compile, unit tests pass"* — rather than what is true in reality: **does the software work end-to-end, hold up under messy inputs, and feel unmistakable in a human's hands?**

Two opposite failure modes dominate agentic engineering today:

1. **Unverified speed ("false-done"):** The agent edits files, runs a shallow build check, rationalizes away missing edge cases, and declares victory while leaving broken flows, silent failures, or generic boilerplate behind.
2. **Over-steering ("process theater"):** Heavy frameworks wrap capable models in dozens of rigid playbooks, forced modes, and micro-managed thinking templates. They burn context window, fight the model's own judgment, and still miss product quality.

`hstack` takes a third path: **minimal steering on *how* an agent works, strict verification on *reality and craft*.** Give any capable agent a sharp definition of quality, plain-language alignment, an explicit acceptance contract, and a loop that forces it to test and critique the live artifact skeptically — then let the model choose how to solve the problem.

| `hstack` Leaves Free (Model Autonomy) | `hstack` Holds Firm (Non-Negotiable Bar) |
| :--- | :--- |
| How the model explores and plans internally | Restating intent in plain words and agreeing on observable outcomes before non-trivial work |
| Language idioms, architecture, and implementation path | Executing and observing the real running software |
| Tooling choices and internal decomposition | Skeptical critique of craft, edge states, and fit-and-finish |
| Visual aesthetic suited to the problem domain | Honest evidence reporting (never faking unverified checks) |

---

## 2. Five Universal Laws of Premium Software

Across enduring software — from industrial and interaction foundations (Dieter Rams, Don Norman, Ben Shneiderman, Ken Kocienda) to modern craft leaders (Linear, Stripe, Things 3, iA Writer, Superhuman, Figma, Raycast, `clig.dev`, TigerStyle) — five laws hold regardless of surface or stack:

### I. Reality over Theory ("Touch the running thing")
Quality cannot be inferred from reading source diffs. In *Creative Selection*, Ken Kocienda captured Apple's core engineering rule as *demos over dogma*: an idea is only a hypothesis until you run it, put it in a user's hands, and feel where it stalls. For an agent, this means **never substituting mental simulation for execution.** Run the binary, invoke the command, call the endpoint, render and operate the screen.

### II. Responsiveness as Trust
Speed is a product design property, not a later optimization. Sub-100ms acknowledgment feels direct and alive; sluggishness or unexplained silence breaks flow and breeds distrust (Superhuman, Linear, Raycast). Every interaction — click, keypress, terminal invocation, or API request — owes immediate acknowledgment, clear progress when work takes time, and zero dead ends.

### III. Subtractive Clarity & Opinionated Defaults
Great software wins by what it leaves out (Dieter Rams, iA Writer, Things 3). Every extra option, border, flag, or configuration knob taxes human working memory. Establish **one obvious default path** that works cleanly out of the box, and reveal advanced power through progressive disclosure instead of flattening every capability onto one noisy surface.

### IV. Honesty at the Edges
Anyone can polish the happy path. Trust is forged at the boundaries: empty states, slow networks, malformed inputs, partial failures, retries, narrow viewports, undo, and reversibility (Ben Shneiderman, Stripe). Premium software never fails silently, never corrupts or discards user work, and explains errors in plain language with a concrete path forward.

### V. Predictability & Invariants
Software should behave like a reliable precision tool, not a guessing game. Consistent conventions build muscle memory; explicit contracts and bounds prevent impossible states from propagating quietly (TigerStyle). Every user or caller action must reach **clear closure** — no one should ever be left wondering, *"Did that actually save?"*

---

## 3. Why Users Come Back: Earned Retention vs. Dark Patterns

Retention is not a growth trick; it is the compounding return on trust. Products that keep loyal users for years (Things 3, Figma, Linear, iA Writer, Stripe) rely on intrinsic human drivers rather than behavioral traps:

| Retention Lever | Why Users Return | What Destroys It |
| :--- | :--- | :--- |
| **Emotional safety** | Predictable behavior, reversible actions, honest status, zero silent data loss. | Cryptic failures, unexpected layout jumps, destructive surprises, lost work. |
| **Competence & flow** | The tool makes *the user* feel fast and sharp; rewards muscle memory and stays out of the way. | Modal interruptions, inconsistent rules, tedious multi-step friction on common paths. |
| **Compounding ownership** | Every session leaves the user's artifacts cleaner and richer without hostile lock-in. | Feature bloat, gradual slowdown, export traps, visual clutter. |
| **Unambiguous closure** | Actions confirm cleanly and finished work feels finished. | Dead clicks, indefinite spinners, silent background failures. |

`hstack` explicitly rejects **dark-pattern retention** — artificial urgency, nag banners, confirm-shaming, cluttered upsells, or friction-heavy exits. An agent building software optimizes for clarity, velocity, and reliability, never manipulation.

---

## 4. Shaping Work for Teams & Agents (Vertical Slices)

When a lead or team turns ideas into specs and tickets for multiple engineers or agents to execute independently, **how work is sliced determines whether verification stays real:**

- **Slice vertically, never by layer (tracer bullets):** Horizontal tickets (*"build schema"*, *"add endpoints"*, *"wire UI"*) cannot be run or verified from a user's perspective and breed integration drift. Every ticket cuts end-to-end through all required layers as a narrow, independently demoable and verifiable behavior.
- **Read the codebase before asking the human:** When shaping a spec, resolve factual questions by inspecting the repository first; ask the human only for product, UX, or architectural choices the code cannot answer.
- **Cold-start self-containment:** Size each ticket to fit cleanly inside a single fresh context window (human or agent) with explicit goal, acceptance criteria, edge states, and blocking dependencies — zero reliance on private chat history.
- **Fresh context per ticket (isolate execution & critique):** Long conversations accumulate stale diffs and confirmation bias. Execute each vertical-slice ticket in a fresh context (a dedicated subagent when the host supports it, or a fresh session otherwise), and separate building from skeptical critique so neither pollutes the other.

---

## 5. Domain Craft Lenses

To avoid steering models toward one visual cliché or boilerplate stack, `hstack` defines **observable, verifiable qualities** rather than aesthetic prescriptions (no hardcoded fonts, color hexes, or frameworks). Only the lens(es) matching the target surface apply:

### User Interfaces & Apps (Web, Desktop, Mobile)
- **2-second visual hierarchy:** A first glance reveals one unmistakable focal point; spacing, typography scale, and contrast organize content before boxes or heavy borders do.
- **Complete state integrity:** Every view intentionally handles **empty, loading, populated, error, overflow/long-text, and narrow-viewport** states — no dead controls, clipped labels, raw stack traces, or layout jumps.
- **Affordances & immediate feedback *(Norman)*:** Interactive elements visibly invite action, expose distinct hover, focus, active, and disabled states, respond immediately, and keep motion purposeful and interruptible (never delaying repeat actions or keyboard shortcuts).
- **Intentional coherence:** The interface feels like one unified system tailored to its domain — not raw unstyled components or generic "AI template" padding and decorative gradients.
- **Ergonomics & copy:** High contrast, full keyboard operability, comfortable hit targets, and crisp human language free of jargon or filler.
- **How to verify:** Exercise the real rendered UI across happy paths and edge states (empty, error, narrow width, keyboard flow) via live browser/UI inspection where available; inspect DOM/rendered behavior and state transitions directly.

### CLIs & Developer Tools (`clig.dev` ethos)
- **Discoverability & actionable errors:** `--help` is scannable with concrete examples; failures tell the user *what* went wrong and *how to fix it* rather than dumping raw tracebacks.
- **Predictable conventions & defaults:** Common tasks succeed with minimal flags; subcommands, flags, and exit codes stay consistent across the tool.
- **Clean stream discipline:** `stdout` carries primary output, `stderr` carries diagnostics and progress, non-zero exit codes reflect failures accurately, and machine-readable modes (e.g., `--json` or non-TTY detection) compose cleanly in pipes.
- **Safety on destructive actions:** Irreversible operations require confirmation, safe defaults, or `--dry-run` support.
- **How to verify:** Invoke the actual compiled/installed CLI binary in a terminal covering help output, valid invocations, invalid arguments, non-zero exit codes, and piped vs. interactive output.

### APIs & Backends (Stripe ethos)
- **Consumer-centric design:** Resources and operations model the caller's domain rather than leaking raw internal storage tables.
- **Predictable semantics & errors:** Consistent status codes, boundary validation, and structured error responses with stable codes and actionable messages — never `200 OK` masking a failure.
- **Safety under retries & concurrency:** Mutations account for idempotency, transactional boundaries, timeouts, and partial failures so flaky networks do not duplicate side effects or corrupt data.
- **Contract discipline:** Schemas and boundaries are enforced explicitly, promised compatibility holds, and failures emit clean diagnostics without leaking secrets.
- **How to verify:** Send real requests against a running service or test harness covering valid contracts, validation failures, auth/boundary cases, and duplicate/retry paths.

### Libraries & Core Systems (TigerStyle / clarity ethos)
- **Small, hard-to-misuse surface:** Expose the narrowest public API that solves the problem cleanly; make invalid states unrepresentable or reject them at entry.
- **Explicit invariants & loud failure:** Assert preconditions and invariants early so impossible states fail immediately instead of drifting silently downstream.
- **Bounded & deterministic behavior:** Explicit resource bounds, timeouts, and cleanup; avoid hidden global state, surprise allocations on hot paths, or non-deterministic side effects.
- **Behavior-focused verification:** Tests prove public guarantees, boundary values, failure modes, and invariants — not mocked echoes of implementation lines.
- **How to verify:** Execute the real test suite alongside boundary, stress, invariant, and failure-injection checks against public interfaces.

---

## 6. What `hstack` Explicitly Rejects

- **Intent drift ("building the wrong thing cleanly"):** Jumping into edits from a noisy or ambiguous prompt without first restating the user's real goal, underlying problem, assumptions, and non-goals in plain language (never parroting the prompt verbatim).
- **Horizontal layer slicing ("unverifiable fragments"):** Splitting work into isolated technical layers that cannot be run, demoed, or verified until everything else lands.
- **False-done:** Declaring completion from code reading, compilation, or typechecks without running and observing the actual behavior.
- **Self-praise bias:** Letting the builder grade its own work gently ("looks good") instead of running a skeptical evaluation against the contract and craft bar.
- **Slop & speculative bloat:** Unrequested abstractions, defensive try/catch blocks swallowing real errors, dead code, decorative clutter, or verbose filler replacing clarity.
- **Hidden uncertainty:** Guessing or fabricating verification outcomes. Whenever something could not be executed or inspected, `hstack` requires stating the exact unverified gap plainly.
