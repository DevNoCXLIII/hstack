#!/usr/bin/env bash
# Shared core dispatcher for hstack transparent PATH shims.
# Sourced by individual shims in shims/bin/<tool>.

HSTACK_SHIM_LIB_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

hstack_shim_strip_dir_from_path() {
  local target_dir="$1"
  local target_phys=""
  if [[ -d "$target_dir" ]]; then
    target_phys="$(cd "$target_dir" && pwd -P)"
  fi

  local new_path=""
  local entry=""
  local entry_phys=""
  local IFS=':'
  for entry in $PATH; do
    [[ -z "$entry" ]] && continue
    if [[ "$entry" == "$target_dir" ]]; then
      continue
    fi
    if [[ -n "$target_phys" && -d "$entry" ]]; then
      entry_phys="$(cd "$entry" && pwd -P 2>/dev/null || true)"
      if [[ "$entry_phys" == "$target_phys" ]]; then
        continue
      fi
    fi
    if [[ -z "$new_path" ]]; then
      new_path="$entry"
    else
      new_path="${new_path}:$entry"
    fi
  done
  printf '%s' "$new_path"
}

hstack_shim_has_bypass_flag() {
  local arg=""
  for arg in "$@"; do
    case "$arg" in
      -h|--help|-V|--version|help|version|\
      --json|--json=*|--format|--format=*|--message-format|--message-format=*|\
      --reporter|--reporter=*|--output-format|--output-format=*|\
      --list|--collect-only|--dry-run|\
      -w|--watch|--watchAll|--ui|--headed|--debug|--inspect|--interactive)
        return 0
        ;;
    esac
  done
  return 1
}

hstack_shim_should_compact() {
  # Explicit raw bypass always wins.
  if [[ "${HSTACK_RAW:-0}" == "1" ]]; then
    return 1
  fi
  # Prevent nested double-shimming (e.g. playwright invoking cargo build).
  if [[ "${HSTACK_SHIM_ACTIVE:-0}" == "1" ]]; then
    return 1
  fi
  # Option 1: Interactive human terminals pass through raw unless HSTACK_SHIMS=1.
  if [[ -t 1 && "${HSTACK_SHIMS:-0}" != "1" ]]; then
    return 1
  fi
  return 0
}

hstack_shim_now_ms() {
  if date +%s%3N >/dev/null 2>&1; then
    local val
    val="$(date +%s%3N)"
    if [[ "$val" =~ ^[0-9]+$ ]]; then
      printf '%s' "$val"
      return 0
    fi
  fi
  printf '%s000' "$(date +%s)"
}

# Usage: hstack_shim_run <tool_name> <kind> <shim_bin_dir> -- <args...>
# If <kind> is "passthrough", executes the real binary directly without filtering.
hstack_shim_run() {
  local tool_name="$1"
  local kind="$2"
  local shim_bin_dir="$3"
  shift 3
  if [[ "${1:-}" == "--" ]]; then
    shift
  fi

  local clean_path
  clean_path="$(hstack_shim_strip_dir_from_path "$shim_bin_dir")"

  local real_bin
  real_bin="$(PATH="$clean_path" command -v "$tool_name" 2>/dev/null || true)"
  if [[ -z "$real_bin" ]]; then
    echo "hstack-shim: $tool_name: command not found" >&2
    exit 127
  fi

  if [[ "$kind" == "passthrough" ]] || ! hstack_shim_should_compact || hstack_shim_has_bypass_flag "$@"; then
    PATH="$clean_path" exec "$real_bin" "$@"
  fi

  local summarizer="$HSTACK_SHIM_LIB_DIR/summarize.py"

  local log_dir="${HSTACK_SHIM_LOG_DIR:-${TMPDIR:-/tmp}/hstack-shims}"
  mkdir -p "$log_dir" 2>/dev/null || log_dir="/tmp"
  local ts
  ts="$(date +%Y%m%d-%H%M%S)"
  local log_file="$log_dir/${tool_name}-${ts}-$$.log"

  local start_ms end_ms elapsed_ms exit_code
  start_ms="$(hstack_shim_now_ms)"

  set +e
  HSTACK_SHIM_ACTIVE=1 "$real_bin" "$@" >"$log_file" 2>&1
  exit_code=$?
  set -e

  end_ms="$(hstack_shim_now_ms)"
  elapsed_ms=$(( end_ms - start_ms ))
  if [[ "$elapsed_ms" -lt 0 ]]; then
    elapsed_ms=0
  fi

  # Build a short readable command label (tool + up to first 4 args).
  local cmd_label="$tool_name"
  local shown=0
  local a=""
  for a in "$@"; do
    if [[ "$shown" -ge 4 ]]; then
      cmd_label="$cmd_label ..."
      break
    fi
    cmd_label="$cmd_label $a"
    shown=$(( shown + 1 ))
  done

  if [[ -f "$summarizer" ]] && command -v python3 >/dev/null 2>&1; then
    python3 "$summarizer" "$kind" "$exit_code" "$elapsed_ms" "$log_file" "$cmd_label"
  else
    # Pure-shell fallback if python3 is unavailable.
    if [[ "$exit_code" -eq 0 ]]; then
      echo "PASS $cmd_label [log: $log_file]"
    else
      echo "FAIL $cmd_label (exit $exit_code)"
      tail -n 40 "$log_file"
      echo "Full log: $log_file (re-run with HSTACK_RAW=1 for raw output)"
    fi
  fi

  exit "$exit_code"
}
