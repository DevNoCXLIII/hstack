#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SETUP_SKILL_DIR="$(cd "$SCRIPT_DIR/.." && pwd -P)"
PLUGIN_SRC="$SETUP_SKILL_DIR/assets/antigravity"
DEFAULT_SKILLS_ROOT="$(cd "$SETUP_SKILL_DIR/.." && pwd -P)"
DEFAULT_SETUP_SKILL_MD="$SETUP_SKILL_DIR/SKILL.md"

HSTACK_SKILLS=(
  hstack
  hstack-align
  hstack-critique
  hstack-setup
  hstack-spec
  hstack-verify
)

DEST_DIR="$PWD"
GLOBAL_MODE=0
INSTALL_MODE="copy"
SKILLS_ROOT="$DEFAULT_SKILLS_ROOT"
RULES_SRC=""
UPDATE_MODE=0
DRY_RUN=0
CLEANUP_LOOSE=0

usage() {
  cat <<'EOF'
Usage: install-antigravity-plugin.sh [options]

Stage the opt-in hstack Antigravity plugin (plugin.json, hooks.json, PreToolUse hook,
rules/AGENTS.md, and hstack* skills) from bundled hstack-setup assets.

Options:
  --dest <dir>          Target repository root (installs into <dir>/.agents/plugins/hstack; default: $PWD)
  --global              Install into $HOME/.gemini/config/plugins/hstack instead of --dest
  --mode <copy|symlink> Stage files/skills via copy (default) or symlink
  --skills-root <dir>   Directory containing sibling hstack* skill folders (default: parent of hstack-setup)
  --rules-src <file>    Markdown file for rules/AGENTS.md (default: extracted from hstack-setup/SKILL.md)
  --cleanup-loose       After copying, remove loose hstack* dirs from ~/.gemini/config/skills (with --global)
                        or <dest>/.agents/skills (project install); unrelated skills are untouched
  --update, --force     Overwrite an existing plugin directory atomically
  --dry-run             Print planned changes without writing or deleting anything
  -h, --help            Show this help message and exit

Exit codes:
  0  Completed successfully (or skipped because plugin already exists)
  1  Installation error (missing source assets, invalid destination, or staging failure)
  2  Invalid CLI arguments

Examples:
  install-antigravity-plugin.sh --global --mode copy
  install-antigravity-plugin.sh --global --mode copy --cleanup-loose
  install-antigravity-plugin.sh --dest /path/to/repo --update
EOF
}

require_arg() {
  local opt="$1"
  local remaining="$2"
  local val="${3:-}"
  if [[ "$remaining" -lt 2 || -z "$val" ]]; then
    echo "Error: $opt requires a value. Run 'install-antigravity-plugin.sh --help' for usage." >&2
    exit 2
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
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
    --mode)
      require_arg "--mode" "$#" "${2:-}"
      INSTALL_MODE="$2"
      shift 2
      ;;
    --mode=*)
      INSTALL_MODE="${1#--mode=}"
      shift
      ;;
    --skills-root)
      require_arg "--skills-root" "$#" "${2:-}"
      SKILLS_ROOT="$2"
      shift 2
      ;;
    --skills-root=*)
      SKILLS_ROOT="${1#--skills-root=}"
      [[ -n "$SKILLS_ROOT" ]] || { echo "Error: --skills-root requires a value." >&2; exit 2; }
      shift
      ;;
    --rules-src)
      require_arg "--rules-src" "$#" "${2:-}"
      RULES_SRC="$2"
      shift 2
      ;;
    --rules-src=*)
      RULES_SRC="${1#--rules-src=}"
      [[ -n "$RULES_SRC" ]] || { echo "Error: --rules-src requires a value." >&2; exit 2; }
      shift
      ;;
    --cleanup-loose)
      CLEANUP_LOOSE=1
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
      echo "Error: Unknown option '$1'. Run 'install-antigravity-plugin.sh --help' for usage." >&2
      exit 2
      ;;
    *)
      echo "Error: Unexpected argument '$1'. Run 'install-antigravity-plugin.sh --help' for usage." >&2
      exit 2
      ;;
  esac
done

if [[ "$INSTALL_MODE" != "copy" && "$INSTALL_MODE" != "symlink" ]]; then
  echo "Error: Invalid --mode '$INSTALL_MODE' (expected 'copy' or 'symlink')." >&2
  exit 2
fi

PLUGIN_JSON="$PLUGIN_SRC/plugin.json"
HOOKS_JSON="$PLUGIN_SRC/hooks.json"
HOOK_SCRIPT="$PLUGIN_SRC/hooks/pre-tool-use.py"
if [[ ! -f "$PLUGIN_JSON" || ! -f "$HOOKS_JSON" || ! -f "$HOOK_SCRIPT" ]]; then
  echo "Error: Bundled Antigravity plugin assets not found under $PLUGIN_SRC" >&2
  exit 1
fi

if [[ ! -d "$SKILLS_ROOT" ]]; then
  echo "Error: --skills-root directory not found: $SKILLS_ROOT" >&2
  exit 1
fi
SKILLS_ROOT="$(cd "$SKILLS_ROOT" && pwd -P)"

for skill_name in "${HSTACK_SKILLS[@]}"; do
  if [[ ! -f "$SKILLS_ROOT/$skill_name/SKILL.md" ]]; then
    echo "Error: Missing sibling skill '$skill_name' under $SKILLS_ROOT (expected $skill_name/SKILL.md)." >&2
    exit 1
  fi
done

if [[ -n "$RULES_SRC" ]]; then
  if [[ ! -f "$RULES_SRC" ]]; then
    echo "Error: --rules-src file not found: $RULES_SRC" >&2
    exit 1
  fi
  RULES_SRC="$(cd "$(dirname "$RULES_SRC")" && pwd -P)/$(basename "$RULES_SRC")"
elif [[ ! -f "$DEFAULT_SETUP_SKILL_MD" ]]; then
  echo "Error: Missing $DEFAULT_SETUP_SKILL_MD to extract workflow rules." >&2
  exit 1
elif ! command -v python3 >/dev/null 2>&1; then
  echo "Error: python3 is required to extract workflow rules when --rules-src is omitted." >&2
  exit 1
fi

if [[ "$GLOBAL_MODE" -eq 1 ]]; then
  if [[ -z "${HOME:-}" ]]; then
    echo "Error: HOME must be set when using --global." >&2
    exit 1
  fi
  BASE_ROOT="$HOME"
  PLUGIN_DST="$HOME/.gemini/config/plugins/hstack"
  LOOSE_DIR="$HOME/.gemini/config/skills"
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
  PLUGIN_DST="$BASE_ROOT/.agents/plugins/hstack"
  LOOSE_DIR="$BASE_ROOT/.agents/skills"
fi

if [[ "$CLEANUP_LOOSE" -eq 1 && "$INSTALL_MODE" != "copy" ]]; then
  echo "Error: --cleanup-loose requires --mode copy so plugin files never symlink into deleted loose skills." >&2
  exit 2
fi
if [[ "$CLEANUP_LOOSE" -eq 1 && -L "$LOOSE_DIR" ]]; then
  echo "Error: Refusing --cleanup-loose because $LOOSE_DIR is a symlink (-> $(readlink "$LOOSE_DIR")). Remove loose hstack* dirs manually if unused by other harnesses." >&2
  exit 1
fi

if [[ -e "$PLUGIN_DST" && ! -d "$PLUGIN_DST" ]]; then
  echo "Error: Plugin target path exists and is not a directory: $PLUGIN_DST" >&2
  exit 1
fi
if [[ -d "$PLUGIN_DST" && ! -L "$PLUGIN_DST" && "$PLUGIN_DST" -ef "$PLUGIN_SRC" ]]; then
  echo "skip  $PLUGIN_DST (matches source plugin directory)"
  exit 0
fi

extract_snippet_to() {
  local dst="$1"
  python3 -B - "$DEFAULT_SETUP_SKILL_MD" "$dst" <<'PY'
import re
import sys

src_path, dst_path = sys.argv[1], sys.argv[2]
text = open(src_path, encoding="utf-8").read()
m = re.search(r"## Workflow snippet\s+```markdown\r?\n(.*?)\r?\n```", text, re.S)
if not m or not m.group(1).strip():
    print(f"Error: Could not find '## Workflow snippet' markdown block in {src_path}", file=sys.stderr)
    sys.exit(1)
with open(dst_path, "w", encoding="utf-8") as fh:
    fh.write(m.group(1).rstrip() + "\n")
PY
}

stage_file() {
  local src="$1"
  local dst="$2"
  local make_exec="${3:-0}"
  mkdir -p "$(dirname "$dst")"
  if [[ "$INSTALL_MODE" == "copy" ]]; then
    cp "$src" "$dst"
    if [[ "$make_exec" -eq 1 ]]; then
      chmod +x "$dst"
    fi
  else
    ln -s "$src" "$dst"
  fi
}

cleanup_loose_skills() {
  [[ "$CLEANUP_LOOSE" -eq 1 ]] || return 0
  if [[ ! -d "$LOOSE_DIR" || -L "$LOOSE_DIR" ]]; then
    return 0
  fi
  for skill_name in "${HSTACK_SKILLS[@]}"; do
    local entry="$LOOSE_DIR/$skill_name"
    if [[ -e "$entry" || -L "$entry" ]]; then
      if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "[dry-run] remove loose skill $entry"
      else
        rm -rf "$entry"
        echo "clean $entry"
      fi
    fi
  done
}

if [[ -e "$PLUGIN_DST" || -L "$PLUGIN_DST" ]]; then
  if [[ "$UPDATE_MODE" -eq 0 ]]; then
    echo "skip  $PLUGIN_DST (already exists; use --update or --force to overwrite)"
    exit 0
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] update plugin $PLUGIN_DST ($INSTALL_MODE -> $PLUGIN_SRC + skills + rules/AGENTS.md)"
    cleanup_loose_skills
    exit 0
  fi
elif [[ "$DRY_RUN" -eq 1 ]]; then
  echo "[dry-run] install plugin $PLUGIN_DST ($INSTALL_MODE -> $PLUGIN_SRC + skills + rules/AGENTS.md)"
  cleanup_loose_skills
  exit 0
fi

PARENT_DIR="$(dirname "$PLUGIN_DST")"
mkdir -p "$PARENT_DIR"
STAGE_DIR="$(mktemp -d "$PARENT_DIR/.hstack-plugin-stage.XXXXXX")"
BACKUP_DIR=""

cleanup_temp_dirs() {
  if [[ -n "$STAGE_DIR" && -d "$STAGE_DIR" ]]; then
    rm -rf "$STAGE_DIR" || true
  fi
  if [[ -n "$BACKUP_DIR" && ( -e "$BACKUP_DIR" || -L "$BACKUP_DIR" ) && ! -e "$PLUGIN_DST" && ! -L "$PLUGIN_DST" ]]; then
    mv "$BACKUP_DIR" "$PLUGIN_DST" || true
  fi
}
trap cleanup_temp_dirs EXIT INT TERM

set +e
(
  set -euo pipefail
  mkdir -p "$STAGE_DIR/hooks" "$STAGE_DIR/rules" "$STAGE_DIR/skills"
  stage_file "$PLUGIN_JSON" "$STAGE_DIR/plugin.json" 0
  stage_file "$HOOKS_JSON" "$STAGE_DIR/hooks.json" 0
  stage_file "$HOOK_SCRIPT" "$STAGE_DIR/hooks/pre-tool-use.py" 1
  if [[ -n "$RULES_SRC" ]]; then
    stage_file "$RULES_SRC" "$STAGE_DIR/rules/AGENTS.md" 0
  else
    extract_snippet_to "$STAGE_DIR/rules/AGENTS.md"
  fi
  for skill_name in "${HSTACK_SKILLS[@]}"; do
    if [[ "$INSTALL_MODE" == "copy" ]]; then
      cp -RL "$SKILLS_ROOT/$skill_name" "$STAGE_DIR/skills/$skill_name"
    else
      ln -s "$SKILLS_ROOT/$skill_name" "$STAGE_DIR/skills/$skill_name"
    fi
  done
)
STAGE_RC=$?
set -e

if [[ "$STAGE_RC" -ne 0 ]]; then
  echo "Error: Failed to stage Antigravity plugin for $PLUGIN_DST" >&2
  exit 1
fi

if [[ -e "$PLUGIN_DST" || -L "$PLUGIN_DST" ]]; then
  BACKUP_DIR="$(mktemp -d "$PARENT_DIR/.hstack-plugin-backup.XXXXXX")"
  rm -rf "$BACKUP_DIR"
  mv "$PLUGIN_DST" "$BACKUP_DIR"
fi
if ! mv "$STAGE_DIR" "$PLUGIN_DST"; then
  echo "Error: Failed to move staged plugin into $PLUGIN_DST" >&2
  exit 1
fi
STAGE_DIR=""
if [[ -n "$BACKUP_DIR" ]]; then
  if ! rm -rf "$BACKUP_DIR"; then
    echo "Warning: Could not remove temporary backup directory $BACKUP_DIR" >&2
  fi
  BACKUP_DIR=""
fi
trap - EXIT INT TERM

if [[ "$INSTALL_MODE" == "copy" ]]; then
  echo "copy  $PLUGIN_DST (Antigravity plugin)"
else
  echo "link  $PLUGIN_DST (Antigravity plugin -> $SKILLS_ROOT)"
fi

cleanup_loose_skills
