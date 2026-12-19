# Craft Lens: CLIs & Developer Tools

- **Help & defaults:** Scannable `--help`/`-h` with copyable examples; common paths work with minimal flags; consistent names/exit codes.
- **Actionable errors:** State *what* failed, *why*, and *how to fix* — no raw tracebacks or silent failure.
- **Streams & pipes:** `stdout` = primary output only; `stderr` = diagnostics/progress; non-zero exit on failure; clean non-TTY output (no ANSI clutter) and `--json` where scripted.
- **Safety:** Prompt on destructive actions (when interactive), safe defaults, or `--dry-run`.

## Verify

- **Isolate side effects first:** Use `mktemp -d`, fake `HOME`, or `--dry-run`; clean up afterward.
- **Run the real binary** (not mocked parsing): `--help`/zero-arg/missing-arg; happy path inspecting `stdout`, `stderr`, exit code separately; invalid flags/missing files; piped output (`| cat` or `--json`); `--dry-run`/cancel safety.
