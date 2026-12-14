#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SHIMS_SRC="$(cd "$SCRIPT_DIR/../assets/shims" && pwd -P)"

DEST_DIR="$PWD"
GLOBAL_MODE=0
TOOLS_SPEC="all"
UPDATE_MODE=0
DRY_RUN=0
LIST_ONLY=0

usage() {
  cat <<'EOF'
Usage: install-shims.sh [options]

Install hstack transparent PATH shims (for selected tools or all) into a repo or $HOME.

Options:
  --dest <dir>       Target repository root (installs into <dir>/.hstack/shims; default: $PWD)
  --global           Install into $HOME/.hstack/shims instead of --dest
  --tools <list|all> Comma-separated tool names to install, or 'all' (default: all)
  --list             List available shim tool names and exit
  --update, --force  Overwrite existing shim files in place
  --dry-run          Print planned changes without writing anything
  -h, --help         Show this help message and exit

Exit codes:
  0  Completed successfully
  1  Installation error (missing source files or invalid destination)
  2  Invalid CLI arguments or unknown tool name

Examples:
  install-shims.sh --dest /path/to/repo --tools cargo
  install-shims.sh --dest /path/to/repo --tools bun,tsc,vitest,playwright
  install-shims.sh --global --tools all --update
EOF
}

require_arg() {
  local opt="$1"
  local remaining="$2"
  local val="${3:-}"
  if [[ "$remaining" -lt 2 || -z "$val" ]]; then
    echo "Error: $opt requires a value. Run 'install-shims.sh --help' for usage." >&2
    exit 2
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --list)
      LIST_ONLY=1
      shift
      ;;
    --dest)
      require_arg "--dest" "$#" "${2:-}"
      DEST_DIR="$2"
      shift 2
      ;;
    --dest=*)
      DEST_DIR="${1#--dest=}"
      [[ -n "$DEST_DIR" ]] || { echo "Error: --dest requires a value." >&2; exit 2; }
      shift
      ;;
    --global)
      GLOBAL_MODE=1
      shift
      ;;
    --tools)
      require_arg "--tools" "$#" "${2:-}"
      TOOLS_SPEC="$2"
      shift 2
      ;;
    --tools=*)
      TOOLS_SPEC="${1#--tools=}"
      [[ -n "$TOOLS_SPEC" ]] || { echo "Error: --tools requires a value." >&2; exit 2; }
      shift
      ;;
    --update|--force)
      UPDATE_MODE=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -*)
      echo "Error: Unknown option '$1'. Run 'install-shims.sh --help' for usage." >&2
      exit 2
      ;;
    *)
      echo "Error: Unexpected argument '$1'. Run 'install-shims.sh --help' for usage." >&2
      exit 2
      ;;
  esac
done

if [[ ! -d "$SHIMS_SRC/bin" || ! -d "$SHIMS_SRC/lib" ]]; then
  echo "Error: Bundled shims not found at $SHIMS_SRC" >&2
  exit 1
fi

declare -a AVAILABLE_TOOLS=()
for f in "$SHIMS_SRC/bin"/*; do
  [[ -f "$f" ]] && AVAILABLE_TOOLS+=("$(basename "$f")")
done

if [[ "$LIST_ONLY" -eq 1 ]]; then
  printf '%s\n' "${AVAILABLE_TOOLS[@]}"
  exit 0
fi

declare -a SELECTED_TOOLS=()
if [[ "$TOOLS_SPEC" == "all" ]]; then
  SELECTED_TOOLS=("${AVAILABLE_TOOLS[@]}")
else
  IFS=',' read -r -a RAW_TOOLS <<< "$TOOLS_SPEC"
  for tool in "${RAW_TOOLS[@]}"; do
    tool="${tool//[[:space:]]/}"
    [[ -z "$tool" ]] && continue
    if [[ ! -f "$SHIMS_SRC/bin/$tool" ]]; then
      echo "Error: Unknown shim tool '$tool'. Available: ${AVAILABLE_TOOLS[*]}" >&2
      exit 2
    fi
    SELECTED_TOOLS+=("$tool")
  done
  if [[ "${#SELECTED_TOOLS[@]}" -eq 0 ]]; then
    echo "Error: --tools resolved to an empty tool list." >&2
    exit 2
  fi
fi

if [[ "$GLOBAL_MODE" -eq 1 ]]; then
  BASE_ROOT="$HOME"
else
  if [[ -e "$DEST_DIR" && ! -d "$DEST_DIR" ]]; then
    echo "Error: --dest exists and is not a directory: $DEST_DIR" >&2
    exit 2
  fi
  if [[ -d "$DEST_DIR" ]]; then
    BASE_ROOT="$(cd "$DEST_DIR" && pwd)"
  else
    BASE_ROOT="$DEST_DIR"
  fi
fi

SHIMS_DST="$BASE_ROOT/.hstack/shims"
if [[ "$SHIMS_SRC" == "$SHIMS_DST" || ( ! -L "$SHIMS_DST" && "$SHIMS_SRC" -ef "$SHIMS_DST" ) ]]; then
  echo "skip  $SHIMS_DST (matches bundled source shims)"
  exit 0
fi

copy_file() {
  local src="$1"
  local dst="$2"
  if [[ -e "$dst" || -L "$dst" ]]; then
    if [[ "$UPDATE_MODE" -eq 0 ]]; then
      echo "skip  $dst (already exists; use --update to overwrite)"
      return 0
    fi
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] update $dst"
      return 0
    fi
    rm -f "$dst"
  elif [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] copy $dst"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  cp -p "$src" "$dst"
  echo "copy  $dst"
}

for lib_file in "$SHIMS_SRC/lib"/*; do
  [[ -f "$lib_file" ]] || continue
  copy_file "$lib_file" "$SHIMS_DST/lib/$(basename "$lib_file")"
done

for tool in "${SELECTED_TOOLS[@]}"; do
  copy_file "$SHIMS_SRC/bin/$tool" "$SHIMS_DST/bin/$tool"
done

echo "hint  Prepend shims to PATH: export PATH=\"$SHIMS_DST/bin:\$PATH\""
