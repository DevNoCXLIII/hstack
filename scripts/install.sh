#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SOURCE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd -P)"
SKILLS_SRC="$SOURCE_ROOT/skills"
SHIMS_SRC="$SOURCE_ROOT/shims"
TEMPLATE_CONFIG="$SOURCE_ROOT/templates/.hstack/config.yaml"

TARGET="agents"
DEST_DIR="$PWD"
DEST_EXPLICIT=0
GLOBAL_MODE=0
INSTALL_MODE="copy"
INIT_CONFIG=0
INSTALL_SHIMS=0
SHIMS_ONLY=0
DRY_RUN=0
FORCE=0

usage() {
  cat <<'EOF'
Usage: install.sh [options]

Install hstack skills into an agent skills directory without touching unrelated skills.

Options:
  --target <name|path>   Destination skills layout (default: agents)
                         Named targets: agents (.agents/skills), antigravity (.agents/skills
                         locally or ~/.gemini/config/skills with --global), claude (.claude/skills),
                         cursor (.cursor/skills), codex (.codex/skills), all (named targets),
                         or a literal directory path
  --dest <dir>           Target repository root for named targets (default: current directory)
  --global               Resolve named targets under $HOME instead of --dest
  --mode <copy|symlink>  Install via copy (default) or symlink into this hstack repo
  --init                 Copy starter .hstack/config.yaml into <dest>/.hstack/config.yaml
  --shims                Install transparent PATH shims into <dest>/.hstack/shims (or ~/.hstack/shims with --global)
  --shims-only           Install only the transparent PATH shims (skip skills)
  --dry-run              Print planned changes without writing or deleting anything
  --force                Overwrite existing hstack skill folders, shims, and config.yaml
  -h, --help             Show this help message and exit

Exit codes:
  0  Completed successfully
  1  Installation error (missing source files or invalid destination state)
  2  Invalid CLI arguments

Examples:
  ./scripts/install.sh --target agents --dest /path/to/repo --init
  ./scripts/install.sh --target all --global --mode symlink --shims
  ./scripts/install.sh --shims-only --global --mode symlink
  ./scripts/install.sh --target claude --dry-run --init
EOF
}

require_arg() {
  local opt="$1"
  local remaining="$2"
  local val="${3:-}"
  if [[ "$remaining" -lt 2 || -z "$val" ]]; then
    echo "Error: $opt requires a value. Run 'install.sh --help' for usage." >&2
    exit 2
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --target)
      require_arg "--target" "$#" "${2:-}"
      TARGET="$2"
      shift 2
      ;;
    --target=*)
      TARGET="${1#--target=}"
      [[ -n "$TARGET" ]] || { echo "Error: --target requires a value. Run 'install.sh --help' for usage." >&2; exit 2; }
      shift
      ;;
    --dest)
      require_arg "--dest" "$#" "${2:-}"
      DEST_DIR="$2"
      DEST_EXPLICIT=1
      shift 2
      ;;
    --dest=*)
      DEST_DIR="${1#--dest=}"
      [[ -n "$DEST_DIR" ]] || { echo "Error: --dest requires a value. Run 'install.sh --help' for usage." >&2; exit 2; }
      DEST_EXPLICIT=1
      shift
      ;;
    --mode)
      require_arg "--mode" "$#" "${2:-}"
      INSTALL_MODE="$2"
      shift 2
      ;;
    --mode=*)
      INSTALL_MODE="${1#--mode=}"
      shift
      ;;
    --global)
      GLOBAL_MODE=1
      shift
      ;;
    --init)
      INIT_CONFIG=1
      shift
      ;;
    --shims)
      INSTALL_SHIMS=1
      shift
      ;;
    --shims-only)
      INSTALL_SHIMS=1
      SHIMS_ONLY=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --force)
      FORCE=1
      shift
      ;;
    -*)
      echo "Error: Unknown option '$1'. Run 'install.sh --help' for usage." >&2
      exit 2
      ;;
    *)
      echo "Error: Unexpected argument '$1'. Run 'install.sh --help' for usage." >&2
      exit 2
      ;;
  esac
done

if [[ "$INSTALL_MODE" != "copy" && "$INSTALL_MODE" != "symlink" ]]; then
  echo "Error: Invalid --mode '$INSTALL_MODE' (expected 'copy' or 'symlink'). Run 'install.sh --help' for usage." >&2
  exit 2
fi

if [[ ! -d "$SKILLS_SRC" ]]; then
  echo "Error: Source skills directory not found: $SKILLS_SRC" >&2
  exit 1
fi

if [[ -e "$DEST_DIR" && ! -d "$DEST_DIR" ]]; then
  echo "Error: --dest exists and is not a directory: $DEST_DIR" >&2
  exit 2
fi

if [[ -d "$DEST_DIR" ]]; then
  DEST_DIR="$(cd "$DEST_DIR" && pwd)"
fi

base_root="$DEST_DIR"
if [[ "$GLOBAL_MODE" -eq 1 ]]; then
  base_root="$HOME"
fi

declare -a TARGET_DIRS=()
case "$TARGET" in
  agents)      TARGET_DIRS=("$base_root/.agents/skills") ;;
  antigravity)
    if [[ "$GLOBAL_MODE" -eq 1 ]]; then
      TARGET_DIRS=("$HOME/.gemini/config/skills")
    else
      TARGET_DIRS=("$base_root/.agents/skills")
    fi
    ;;
  claude)      TARGET_DIRS=("$base_root/.claude/skills") ;;
  cursor)      TARGET_DIRS=("$base_root/.cursor/skills") ;;
  codex)       TARGET_DIRS=("$base_root/.codex/skills") ;;
  all)
    TARGET_DIRS=(
      "$base_root/.agents/skills"
      "$base_root/.claude/skills"
      "$base_root/.cursor/skills"
      "$base_root/.codex/skills"
    )
    if [[ "$GLOBAL_MODE" -eq 1 ]]; then
      TARGET_DIRS+=("$HOME/.gemini/config/skills")
    fi
    ;;
  *)
    TARGET_DIRS=("$TARGET")
    ;;
esac

declare -a SKILL_NAMES=()
for path in "$SKILLS_SRC"/*; do
  if [[ -d "$path" && -f "$path/SKILL.md" ]]; then
    SKILL_NAMES+=("$(basename "$path")")
  fi
done

if [[ "${#SKILL_NAMES[@]}" -eq 0 ]]; then
  echo "Error: No valid skills found under $SKILLS_SRC" >&2
  exit 1
fi

install_one_skill() {
  local src="$1"
  local dst="$2"

  if [[ "$src" == "$dst" || ( ! -L "$dst" && "$src" -ef "$dst" ) ]]; then
    echo "skip  $dst (matches source directory)"
    return 0
  fi

  if [[ -e "$dst" || -L "$dst" ]]; then
    if [[ "$FORCE" -eq 0 ]]; then
      echo "skip  $dst (already exists; use --force to overwrite)"
      return 0
    fi
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] overwrite $dst ($INSTALL_MODE -> $src)"
      return 0
    fi
    rm -rf "$dst"
  else
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] $INSTALL_MODE $src -> $dst"
      return 0
    fi
  fi

  mkdir -p "$(dirname "$dst")"
  if [[ "$INSTALL_MODE" == "copy" ]]; then
    cp -R "$src" "$dst"
    echo "copy  $dst"
  else
    ln -s "$src" "$dst"
    echo "link  $dst -> $src"
  fi
}

if [[ "$SHIMS_ONLY" -eq 0 ]]; then
  for target_dir in "${TARGET_DIRS[@]}"; do
    if [[ -e "$target_dir" && ! -d "$target_dir" ]]; then
      echo "Error: Target path exists and is not a directory: $target_dir" >&2
      exit 1
    fi
    if [[ -d "$target_dir" ]]; then
      target_dir="$(cd "$target_dir" && pwd -P)"
    fi
    if [[ "$target_dir" -ef "$SKILLS_SRC" ]]; then
      echo "skip  $target_dir (matches hstack source skills directory)"
      continue
    fi
    for skill_name in "${SKILL_NAMES[@]}"; do
      install_one_skill "$SKILLS_SRC/$skill_name" "$target_dir/$skill_name"
    done
  done
fi

if [[ "$INSTALL_SHIMS" -eq 1 ]]; then
  if [[ ! -d "$SHIMS_SRC/bin" || ! -d "$SHIMS_SRC/lib" ]]; then
    echo "Error: Source shims directory not found: $SHIMS_SRC" >&2
    exit 1
  fi
  shims_dst="$base_root/.hstack/shims"
  if [[ "$SHIMS_SRC" == "$shims_dst" || ( ! -L "$shims_dst" && "$SHIMS_SRC" -ef "$shims_dst" ) ]]; then
    echo "skip  $shims_dst (matches source shims directory)"
  elif [[ -e "$shims_dst" || -L "$shims_dst" ]]; then
    if [[ "$FORCE" -eq 0 ]]; then
      echo "skip  $shims_dst (already exists; use --force to overwrite)"
    elif [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] overwrite $shims_dst ($INSTALL_MODE -> $SHIMS_SRC)"
    else
      rm -rf "$shims_dst"
      mkdir -p "$(dirname "$shims_dst")"
      if [[ "$INSTALL_MODE" == "copy" ]]; then
        cp -R "$SHIMS_SRC" "$shims_dst"
        echo "copy  $shims_dst"
      else
        ln -s "$SHIMS_SRC" "$shims_dst"
        echo "link  $shims_dst -> $SHIMS_SRC"
      fi
    fi
  elif [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] $INSTALL_MODE $SHIMS_SRC -> $shims_dst"
  else
    mkdir -p "$(dirname "$shims_dst")"
    if [[ "$INSTALL_MODE" == "copy" ]]; then
      cp -R "$SHIMS_SRC" "$shims_dst"
      echo "copy  $shims_dst"
    else
      ln -s "$SHIMS_SRC" "$shims_dst"
      echo "link  $shims_dst -> $SHIMS_SRC"
    fi
  fi
  echo "hint  Prepend shims to PATH: export PATH=\"$shims_dst/bin:\$PATH\""
fi

if [[ "$INIT_CONFIG" -eq 1 ]]; then
  if [[ "$GLOBAL_MODE" -eq 1 && "$DEST_EXPLICIT" -eq 0 ]]; then
    echo "Warning: Skipping --init because --global was set without an explicit --dest." >&2
  elif [[ ! -f "$TEMPLATE_CONFIG" ]]; then
    echo "Error: Missing starter config template: $TEMPLATE_CONFIG" >&2
    exit 1
  else
    cfg_dst="$DEST_DIR/.hstack/config.yaml"
    if [[ -d "$cfg_dst" && ! -L "$cfg_dst" ]]; then
      echo "Error: Cannot write config; destination is a directory: $cfg_dst" >&2
      exit 1
    elif [[ ! -L "$cfg_dst" && "$TEMPLATE_CONFIG" -ef "$cfg_dst" ]]; then
      echo "skip  $cfg_dst (matches source template)"
    elif [[ -e "$cfg_dst" || -L "$cfg_dst" ]]; then
      if [[ "$FORCE" -eq 0 ]]; then
        echo "skip  $cfg_dst (already exists; use --force to overwrite)"
      elif [[ "$DRY_RUN" -eq 1 ]]; then
        echo "[dry-run] overwrite $cfg_dst (from $TEMPLATE_CONFIG)"
      else
        mkdir -p "$(dirname "$cfg_dst")"
        rm -f "$cfg_dst"
        cp "$TEMPLATE_CONFIG" "$cfg_dst"
        echo "init  $cfg_dst (overwritten)"
      fi
    elif [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] init $cfg_dst (from $TEMPLATE_CONFIG)"
    else
      mkdir -p "$(dirname "$cfg_dst")"
      cp "$TEMPLATE_CONFIG" "$cfg_dst"
      echo "init  $cfg_dst"
    fi
  fi
fi
