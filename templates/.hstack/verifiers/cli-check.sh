#!/usr/bin/env bash
# Starter CLI verifier (clig.dev) — copy to .hstack/verifiers/cli-check.sh and adapt.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: cli-check.sh <cli-binary>
   or: CLI_BIN=/path/to/cli cli-check.sh

Verify --help (exit 0 + stdout), invalid flag handling (non-zero + stderr only), and clean piped stdout.
EOF
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  -*)
    echo "Error: Unknown option '$1'. Run '$0 --help' for usage." >&2
    exit 2
    ;;
esac

CLI_BIN="${1:-${CLI_BIN:-}}"
if [[ -z "$CLI_BIN" ]]; then
  usage >&2
  exit 2
fi
if [[ ! -x "$CLI_BIN" ]]; then
  echo "Error: CLI binary is missing or not executable: $CLI_BIN" >&2
  exit 2
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# 1. --help exits 0 and writes to stdout
rc_help=0
"$CLI_BIN" --help >"$TMP_DIR/help.out" 2>"$TMP_DIR/help.err" || rc_help=$?
if [[ "$rc_help" -ne 0 ]]; then
  echo "FAIL: $CLI_BIN --help exited $rc_help (expected 0)" >&2
  [[ -s "$TMP_DIR/help.err" ]] && cat "$TMP_DIR/help.err" >&2
  exit 1
fi
if [[ ! -s "$TMP_DIR/help.out" ]]; then
  echo "FAIL: $CLI_BIN --help produced empty stdout" >&2
  exit 1
fi

# 2. Invalid flag exits non-zero, writes guidance to stderr, and keeps stdout empty
rc=0
"$CLI_BIN" --definitely-invalid-hstack-flag >"$TMP_DIR/bad.out" 2>"$TMP_DIR/bad.err" || rc=$?
if [[ "$rc" -eq 0 ]]; then
  echo "FAIL: expected non-zero exit code on invalid flag" >&2
  exit 1
fi
if [[ -s "$TMP_DIR/bad.out" ]]; then
  echo "FAIL: invalid flag wrote to stdout instead of stderr" >&2
  exit 1
fi
if [[ ! -s "$TMP_DIR/bad.err" ]]; then
  echo "FAIL: invalid flag produced empty stderr" >&2
  exit 1
fi

# 3. Piped execution emits clean stdout free of ANSI escape sequences
rc_pipe=0
printf '' | "$CLI_BIN" --help | cat >"$TMP_DIR/pipe.out" 2>"$TMP_DIR/pipe.err" || rc_pipe=$?
if [[ "$rc_pipe" -ne 0 ]]; then
  echo "FAIL: piped '$CLI_BIN --help' exited $rc_pipe (expected 0)" >&2
  [[ -s "$TMP_DIR/pipe.err" ]] && cat "$TMP_DIR/pipe.err" >&2
  exit 1
fi
if [[ ! -s "$TMP_DIR/pipe.out" ]]; then
  echo "FAIL: piped '$CLI_BIN --help' produced empty stdout" >&2
  exit 1
fi
if grep -q $'\x1b' "$TMP_DIR/pipe.out"; then
  echo "FAIL: piped stdout contains ANSI escape codes" >&2
  exit 1
fi

echo "CLI PASS: $CLI_BIN (--help, invalid-flag stderr/exit=$rc, clean pipe)"
