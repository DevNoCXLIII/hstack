#!/usr/bin/env bash
# Starter repository smoke verifier — copy to .hstack/verifiers/smoke.sh and adapt.
set -euo pipefail

echo "[1/3] Build / syntax check..."
# Replace with your build or syntax command, e.g.:
# npm run build
# cargo check

echo "[2/3] Automated tests..."
# Replace with your test suite, e.g.:
# npm test
# pytest

echo "[3/3] Live runtime smoke check..."
# Replace with a real end-to-end invocation (never stop at build/typecheck):
# ./bin/app --help
# curl -fsS http://127.0.0.1:3000/health

echo "Customize .hstack/verifiers/smoke.sh for your project before enabling in CI." >&2
exit 1
