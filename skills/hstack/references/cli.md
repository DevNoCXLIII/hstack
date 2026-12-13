# Craft Lens: CLIs & Developer Tools (`clig.dev`)

Evaluate command-line ergonomics, composability, and terminal safety.

## Craft Bar

- **Discoverability & scannable help:** `--help` (and `-h`) prints clean structure, concise descriptions, and practical copyable examples without overwhelming walls of flags.
- **Actionable errors:** Failures tell the caller *what* went wrong, *why* (when known), and *how to fix it* (example command or next step) instead of raw stack traces or silent failure.
- **Predictable conventions & defaults:** Common workflows succeed with minimal flags; subcommands, flag names, and exit codes behave consistently across every command.
- **Clean stream discipline:**
  - `stdout` emits primary command output only.
  - `stderr` carries diagnostics, warnings, prompts, and progress indicators.
  - Exit codes distinguish success (`0`) from failures (`!= 0`) accurately.
- **Pipe & automation friendliness:** Respect non-TTY stdin/stdout cleanly (avoid control-character spinners in pipes) and provide structured output (e.g., `--json`) where scripts consume results.
- **Responsiveness & safety:** Acknowledge slow operations promptly on `stderr`; guard destructive actions with confirmation prompts (when interactive), safe defaults, or `--dry-run`.

## Verification Protocol

- **Isolate side effects first:** Before running any CLI that writes files or mutates user state, isolate the working directory (`mktemp -d`) and `HOME` (or use `--dry-run`), and clean up temporary directories afterward.
- **Invoke the real binary/entrypoint** in a terminal (not just unit tests mocking CLI parsing):
  - Run `--help` / `--version` and verify zero-arg / missing-arg behavior.
  - Execute the happy path end-to-end and inspect `stdout`, `stderr`, and exit code separately.
  - Pass invalid flags, missing files, and malformed inputs to verify clear `stderr` guidance and non-zero exit codes.
  - Test piped execution (`cmd ... | cat` or `--json`) to confirm clean `stdout` free of ANSI escape clutter.
  - Verify `--dry-run` or cancellation on destructive flows without mutating unintended state.
