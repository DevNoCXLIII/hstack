#!/usr/bin/env python3
"""Compact shell output summarizer for hstack transparent PATH shims.

Reads raw command output from a saved log file and prints a concise,
high-signal summary for coding agents while preserving exact failure details.
Zero third-party dependencies (Python 3 stdlib only).
"""

import os
import re
import sys

ANSI_RE = re.compile(r"\x1b\[[0-9;?]*[ -/]*[@-~]|\x1b\][^\x07]*\x07|\r")


def strip_ansi(text: str) -> str:
    return ANSI_RE.sub("", text)


def fmt_elapsed(ms: int) -> str:
    if ms < 1000:
        return f"{ms}ms"
    secs = ms / 1000.0
    if secs < 60:
        return f"{secs:.1f}s"
    mins = int(secs // 60)
    rem = secs - mins * 60
    return f"{mins}m{rem:.1f}s"


def detect_kind(kind: str, text: str) -> str:
    if kind not in ("auto-test", "auto-build"):
        return kind
    if kind == "auto-test":
        if "Running " in text and " using " in text and " worker" in text:
            return "playwright"
        if re.search(r"\b\d+ passed\b.*\b\d+ failed\b", text) and "test result:" in text:
            return "cargo-test"
        if re.search(r"^\s*Test Files\s+\d+", text, re.M):
            return "vitest"
        if re.search(r"^\s*Test Suites:\s+", text, re.M):
            return "jest"
        if re.search(r"^bun test v", text, re.M) or re.search(r"^\s*\d+ pass\s*$", text, re.M):
            return "bun-test"
        if re.search(r"==+ .* (passed|failed|error).* ==+", text):
            return "pytest"
        if re.search(r"^(ok|FAIL)\s+\S+\s+[0-9.]+s", text, re.M):
            return "go-test"
        return "generic-test"
    # auto-build
    if re.search(r"error TS\d+:", text):
        return "tsc"
    if "vite v" in text or "building for production" in text:
        return "vite-build"
    if re.search(r"^\s*(Compiling|Checking|Finished)\s+", text, re.M):
        return "cargo-build"
    return "generic-build"


def parse_cargo_test(text: str, exit_code: int):
    # Cargo can emit multiple "test result:" lines (unit, integration, doctests)
    passed = failed = ignored = 0
    found_summary = False
    for m in re.finditer(
        r"test result:\s+\w+\.\s+(\d+)\s+passed;\s+(\d+)\s+failed;\s+(\d+)\s+ignored;",
        text,
    ):
        found_summary = True
        passed += int(m.group(1))
        failed += int(m.group(2))
        ignored += int(m.group(3))

    counts = None
    if found_summary:
        parts = [f"{passed} passed", f"{failed} failed"]
        if ignored:
            parts.append(f"{ignored} ignored")
        counts = ", ".join(parts)

    if exit_code == 0:
        return counts, []

    lines = text.splitlines()
    diag = []
    # Check for failure blocks first
    in_failures = False
    for line in lines:
        if line.strip() == "failures:":
            in_failures = True
            diag.append(line)
            continue
        if in_failures:
            if line.startswith("test result:"):
                in_failures = False
                continue
            diag.append(line)

    if not diag:
        # Probably a compilation error before tests ran
        diag = extract_rust_errors(lines)

    return counts, diag


def extract_rust_errors(lines):
    diag = []
    capturing = False
    for line in lines:
        if re.match(r"^error(\[E\d+\])?:", line):
            capturing = True
            diag.append(line)
        elif capturing:
            if line.startswith("warning:") or line.startswith("Compiling ") or line.startswith("Checking "):
                capturing = False
            else:
                diag.append(line)
    return diag


def parse_cargo_build(text: str, exit_code: int):
    warnings = len(re.findall(r"^warning(\[[^\]]+\])?:", text, re.M))
    # Subtract summary "warning: `crate` (lib) generated N warnings" lines
    summary_warns = len(re.findall(r"^warning: `[^`]+` .* generated \d+ warning", text, re.M))
    warnings = max(0, warnings - summary_warns)
    counts = f"{warnings} warning(s)" if warnings else None
    if exit_code == 0:
        return counts, []
    return counts, extract_rust_errors(text.splitlines())


def parse_bun_test(text: str, exit_code: int):
    passed = failed = skipped = 0
    found = False
    m_pass = re.search(r"^\s*(\d+)\s+pass\s*$", text, re.M)
    m_fail = re.search(r"^\s*(\d+)\s+fail\s*$", text, re.M)
    m_skip = re.search(r"^\s*(\d+)\s+skip\s*$", text, re.M)
    if m_pass or m_fail:
        found = True
        passed = int(m_pass.group(1)) if m_pass else 0
        failed = int(m_fail.group(1)) if m_fail else 0
        skipped = int(m_skip.group(1)) if m_skip else 0

    counts = None
    if found:
        parts = [f"{passed} passed", f"{failed} failed"]
        if skipped:
            parts.append(f"{skipped} skipped")
        counts = ", ".join(parts)

    if exit_code == 0:
        return counts, []

    diag = []
    lines = text.splitlines()
    capturing = False
    for line in lines:
        s = line.strip()
        if s.startswith("(fail)") or s.startswith("✗") or s.startswith("error:") or "AssertionError" in s:
            capturing = True
            diag.append(line)
        elif capturing:
            if s.startswith("(pass)") or s.startswith("✓"):
                capturing = False
            elif re.match(r"^\d+\s+(pass|fail|skip)$", s):
                capturing = False
            else:
                diag.append(line)
    return counts, diag


def parse_playwright(text: str, exit_code: int):
    # Playwright prints summary lines like "  9 passed (12.3s)", "  2 failed", "  1 skipped", "  1 flaky"
    passed = failed = skipped = flaky = 0
    found = False
    for key, pat in (
        ("passed", r"^\s*(\d+)\s+passed\b"),
        ("failed", r"^\s*(\d+)\s+failed\b"),
        ("skipped", r"^\s*(\d+)\s+skipped\b"),
        ("flaky", r"^\s*(\d+)\s+flaky\b"),
    ):
        matches = re.findall(pat, text, re.M)
        if matches:
            found = True
            val = int(matches[-1])
            if key == "passed":
                passed = val
            elif key == "failed":
                failed = val
            elif key == "skipped":
                skipped = val
            elif key == "flaky":
                flaky = val

    counts = None
    if found:
        parts = [f"{passed} passed", f"{failed} failed"]
        if skipped:
            parts.append(f"{skipped} skipped")
        if flaky:
            parts.append(f"{flaky} flaky")
        counts = ", ".join(parts)

    if exit_code == 0:
        return counts, []

    diag = []
    lines = text.splitlines()
    capturing = False
    for line in lines:
        # Failure blocks start with "  1) [project] › file.spec.ts:..." or "Error: ..."
        if re.match(r"^\s*\d+\)\s+\[", line) or re.match(r"^\s*\d+\)\s+\S+\.spec\.", line) or line.startswith("Error: "):
            capturing = True
            diag.append(line)
        elif capturing:
            if re.match(r"^\s*\d+\s+(passed|failed|skipped|flaky)\b", line):
                capturing = False
            else:
                diag.append(line)
    return counts, diag


def parse_vitest_or_jest(text: str, exit_code: int):
    # Vitest: "Tests  12 passed (12)" or "Tests  2 failed | 10 passed (12)"
    # Jest:   "Tests:       2 failed, 10 passed, 12 total"
    counts = None
    m = re.search(r"^\s*Tests:?\s+(.+)$", text, re.M)
    if m:
        counts = re.sub(r"\s+", " ", m.group(1).strip())

    if exit_code == 0:
        return counts, []

    diag = []
    capturing = False
    for line in text.splitlines():
        s = line.strip()
        if s.startswith(("FAIL ", "● ", "× ", "❯ ", "AssertionError", "Error:")):
            capturing = True
            diag.append(line)
        elif capturing:
            if s.startswith(("PASS ", "✓ ", "Test Files", "Test Suites:")):
                capturing = False
            else:
                diag.append(line)
    return counts, diag


def parse_pytest(text: str, exit_code: int):
    counts = None
    matches = re.findall(r"=+\s+([^=]+?)\s+in\s+[0-9.]+s\s+=+", text)
    if matches:
        counts = matches[-1].strip()

    if exit_code == 0:
        return counts, []

    diag = []
    lines = text.splitlines()
    in_fail = False
    for line in lines:
        if re.match(r"^=+\s+(FAILURES|ERRORS|short test summary info)\s+=+$", line):
            in_fail = True
            diag.append(line)
            continue
        if in_fail:
            if re.match(r"^=+\s+.*\s+in\s+[0-9.]+s\s+=+$", line):
                in_fail = False
                continue
            diag.append(line)
    if not diag:
        diag = [l for l in lines if l.startswith(("FAILED ", "ERROR ", "E   "))]
    return counts, diag


def parse_go_test(text: str, exit_code: int):
    passed = len(re.findall(r"^--- PASS:", text, re.M))
    failed = len(re.findall(r"^--- FAIL:", text, re.M))
    pkg_ok = len(re.findall(r"^ok\s+\S+", text, re.M))
    pkg_fail = len(re.findall(r"^FAIL\s+\S+", text, re.M))
    counts = None
    if passed or failed:
        counts = f"{passed} passed, {failed} failed"
    elif pkg_ok or pkg_fail:
        counts = f"{pkg_ok} pkg ok, {pkg_fail} pkg failed"

    if exit_code == 0:
        return counts, []

    diag = []
    capturing = False
    for line in text.splitlines():
        if line.startswith(("--- FAIL:", "FAIL\t", "FAIL ", "# ")):
            capturing = True
            diag.append(line)
        elif capturing:
            if line.startswith(("--- PASS:", "ok\t", "ok ")):
                capturing = False
            else:
                diag.append(line)
    return counts, diag


def parse_tsc(text: str, exit_code: int):
    errs = [l for l in text.splitlines() if re.search(r"error TS\d+:", l)]
    counts = f"{len(errs)} error(s)" if errs else None
    if exit_code == 0:
        return None, []
    return counts, errs


def parse_vite_build(text: str, exit_code: int):
    if exit_code == 0:
        m = re.search(r"built in\s+([0-9.]+m?s)", text)
        return (f"built in {m.group(1)}" if m else None), []
    lines = text.splitlines()
    diag = [l for l in lines if any(k in l.lower() for k in ("error", "failed", "✖", "ts"))]
    return None, diag


def fallback_tail(text: str, limit: int = 40):
    non_empty = [l for l in text.splitlines() if l.strip()]
    return non_empty[-limit:]


def main():
    if len(sys.argv) < 6:
        print("Usage: summarize.py <kind> <exit_code> <elapsed_ms> <log_file> <cmd_label>", file=sys.stderr)
        sys.exit(2)

    raw_kind = sys.argv[1]
    exit_code = int(sys.argv[2])
    elapsed_ms = int(sys.argv[3])
    log_file = sys.argv[4]
    cmd_label = sys.argv[5]
    max_lines = int(os.environ.get("HSTACK_SHIM_MAX_LINES", "80"))

    try:
        with open(log_file, "r", encoding="utf-8", errors="replace") as fh:
            raw_text = fh.read()
    except OSError as exc:
        print(f"{'PASS' if exit_code == 0 else 'FAIL'} {cmd_label} (exit {exit_code}, log unreadable: {exc})")
        return

    text = strip_ansi(raw_text)
    kind = detect_kind(raw_kind, text)
    elapsed = fmt_elapsed(elapsed_ms)

    parsers = {
        "cargo-test": parse_cargo_test,
        "cargo-build": parse_cargo_build,
        "bun-test": parse_bun_test,
        "playwright": parse_playwright,
        "vitest": parse_vitest_or_jest,
        "jest": parse_vitest_or_jest,
        "pytest": parse_pytest,
        "go-test": parse_go_test,
        "tsc": parse_tsc,
        "vite-build": parse_vite_build,
    }

    parser = parsers.get(kind)
    counts = None
    diag = []
    if parser:
        counts, diag = parser(text, exit_code)

    if exit_code == 0:
        detail = f" — {counts}" if counts else ""
        print(f"PASS {cmd_label}{detail} ({elapsed}) [log: {log_file}]")
        return

    detail = f" — {counts}" if counts else ""
    print(f"FAIL {cmd_label} (exit {exit_code}, {elapsed}){detail}")

    # Trim leading/trailing blank lines in diagnostics
    while diag and not diag[0].strip():
        diag.pop(0)
    while diag and not diag[-1].strip():
        diag.pop()

    if not diag:
        diag = fallback_tail(text, min(40, max_lines))

    if len(diag) > max_lines:
        omitted = len(diag) - max_lines
        diag = diag[:max_lines]
        diag.append(f"... ({omitted} more diagnostic line(s) omitted; see full log)")

    for line in diag:
        print(line)
    print(f"Full log: {log_file} (re-run with HSTACK_RAW=1 for raw output)")


if __name__ == "__main__":
    main()
