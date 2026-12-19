#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SOURCE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd -P)"
SKILLS_SRC="$SOURCE_ROOT/skills"
SHIMS_SRC="$SOURCE_ROOT/skills/hstack-setup/assets/shims"
PLUGIN_INSTALLER="$SOURCE_ROOT/skills/hstack-setup/scripts/install-antigravity-plugin.sh"
AGENTS_SNIPPET="$SOURCE_ROOT/templates/.hstack/AGENTS.snippet.md"
TEMPLATE_CONFIG="$SOURCE_ROOT/templates/.hstack/config.yaml"
MANIFEST_FILE="${HSTACK_MANIFEST:-$HOME/.hstack/installed.list}"

TARGET="agents"
TARGET_EXPLICIT=0
DEST_DIR="$PWD"
DEST_EXPLICIT=0
GLOBAL_MODE=0
INSTALL_MODE="copy"
INIT_CONFIG=0
INSTALL_SHIMS=0
SHIMS_ONLY=0
UPDATE_MODE=0
UPDATE_ALL=0
PULL_FIRST=0
DRY_RUN=0
FORCE=0

usage() {
  cat <<'EOF'
Usage: install.sh [options]

Install or update hstack skills and transparent PATH shims without touching unrelated skills.

Options:
  --target <name|path>   Destination skills layout (default: agents)
                         Named targets: agents (.agents/skills), antigravity (.agents/skills
                         locally or ~/.gemini/config/skills with --global), antigravity-plugin
                         (.agents/plugins/hstack locally or ~/.gemini/config/plugins/hstack with
                         --global), claude (.claude/skills), cursor (.cursor/skills),
                         codex (.codex/skills), all (loose named targets), or a literal directory path
  --dest <dir>           Target repository root for named targets (default: current directory)
  --global               Resolve named targets under $HOME instead of --dest
  --mode <copy|symlink>  Install via copy (default) or symlink into this hstack repo
  --init                 Copy starter .hstack/config.yaml into <dest>/.hstack/config.yaml
  --shims                Install transparent PATH shims into <dest>/.hstack/shims (or ~/.hstack/shims with --global)
  --shims-only           Install only the transparent PATH shims (skip skills)
  --update               Refresh existing hstack skills/shims in place without overwriting .hstack/config.yaml
  --update-all           Refresh all global and repo targets recorded in ~/.hstack/installed.list
  --pull                 Fast-forward this hstack repo (git pull --ff-only) before installing/updating
  --dry-run              Print planned changes without writing or deleting anything
  --force                Overwrite existing hstack skill folders, shims, and (with --init) config.yaml
  -h, --help             Show this help message and exit

Exit codes:
  0  Completed successfully
  1  Installation or git pull error
  2  Invalid CLI arguments

Examples:
  ./scripts/install.sh --target agents --dest /path/to/repo --init
  ./scripts/install.sh --target antigravity-plugin --global --mode symlink
  ./scripts/install.sh --target all --global --mode symlink --shims
  ./scripts/install.sh --shims-only --global --mode symlink
  ./scripts/install.sh --pull --update-all
  ./scripts/install.sh --pull --update --target all --global --shims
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
      TARGET_EXPLICIT=1
      shift 2
      ;;
    --target=*)
      TARGET="${1#--target=}"
      [[ -n "$TARGET" ]] || { echo "Error: --target requires a value. Run 'install.sh --help' for usage." >&2; exit 2; }
      TARGET_EXPLICIT=1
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
    --update)
      UPDATE_MODE=1
      shift
      ;;
    --update-all)
      UPDATE_ALL=1
      UPDATE_MODE=1
      shift
      ;;
    --pull)
      PULL_FIRST=1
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

if [[ "$UPDATE_ALL" -eq 1 ]]; then
  if [[ "$DEST_EXPLICIT" -eq 1 || "$TARGET_EXPLICIT" -eq 1 || "$GLOBAL_MODE" -eq 1 || "$INIT_CONFIG" -eq 1 || "$INSTALL_SHIMS" -eq 1 ]]; then
    echo "Error: --update-all cannot be combined with --target, --dest, --global, --init, --shims, or --shims-only." >&2
    exit 2
  fi
fi

if [[ "$PULL_FIRST" -eq 1 ]]; then
  if [[ ! -d "$SOURCE_ROOT/.git" && ! -f "$SOURCE_ROOT/.git" ]]; then
    echo "Error: --pull requires $SOURCE_ROOT to be a git repository." >&2
    exit 1
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] git -C $SOURCE_ROOT pull --ff-only"
  else
    echo "pull  $SOURCE_ROOT"
    if ! git -C "$SOURCE_ROOT" pull --ff-only; then
      echo "Error: Failed to fast-forward $SOURCE_ROOT. Commit/stash local changes or pull manually." >&2
      exit 1
    fi
  fi
fi

if [[ ! -d "$SKILLS_SRC" ]]; then
  echo "Error: Source skills directory not found: $SKILLS_SRC" >&2
  exit 1
fi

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

record_manifest_entry() {
  local scope="$1"
  local dest="$2"
  local target="$3"
  local mode="$4"
  local component="$5"

  if [[ "$DRY_RUN" -eq 1 ]]; then
    return 0
  fi

  mkdir -p "$(dirname "$MANIFEST_FILE")"
  local tmp_file
  tmp_file="$(mktemp "${MANIFEST_FILE}.XXXXXX")"

  {
    printf '# hstack installed targets (managed by scripts/install.sh)\n'
    printf '# scope\tdest\ttarget\tmode\tcomponent\n'
    if [[ -f "$MANIFEST_FILE" ]]; then
      while IFS=$'\t' read -r m_scope m_dest m_target m_mode m_comp || [[ -n "${m_scope:-}" ]]; do
        [[ -z "${m_scope:-}" || "${m_scope:0:1}" == "#" ]] && continue
        if [[ "$m_scope" == "$scope" && "$m_dest" == "$dest" && "$m_target" == "$target" && "$m_comp" == "$component" ]]; then
          continue
        fi
        printf '%s\t%s\t%s\t%s\t%s\n' "$m_scope" "$m_dest" "$m_target" "$m_mode" "$m_comp"
      done < "$MANIFEST_FILE"
    fi
    printf '%s\t%s\t%s\t%s\t%s\n' "$scope" "$dest" "$target" "$mode" "$component"
  } > "$tmp_file"

  mv "$tmp_file" "$MANIFEST_FILE"
}

install_one_skill() {
  local src="$1"
  local dst="$2"
  local mode="$3"
  local allow_replace="$4"

  if [[ "$src" == "$dst" || ( ! -L "$dst" && "$src" -ef "$dst" ) ]]; then
    echo "skip  $dst (matches source directory)"
    return 0
  fi

  if [[ "$mode" == "symlink" && -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
    echo "ok    $dst (up to date)"
    return 0
  fi

  if [[ -e "$dst" || -L "$dst" ]]; then
    if [[ "$allow_replace" -eq 0 ]]; then
      echo "skip  $dst (already exists; use --update or --force to overwrite)"
      return 0
    fi
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] update $dst ($mode -> $src)"
      return 0
    fi
    rm -rf "$dst"
  else
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] $mode $src -> $dst"
      return 0
    fi
  fi

  mkdir -p "$(dirname "$dst")"
  if [[ "$mode" == "copy" ]]; then
    cp -R "$src" "$dst"
    echo "copy  $dst"
  else
    ln -s "$src" "$dst"
    echo "link  $dst -> $src"
  fi
}

install_antigravity_plugin() {
  local base_root="$1"
  local is_global="$2"
  local mode="$3"
  local allow_replace="$4"

  PLUGIN_INSTALLED=0
  if [[ ! -f "$PLUGIN_INSTALLER" ]]; then
    echo "Error: Missing Antigravity plugin installer: $PLUGIN_INSTALLER" >&2
    exit 1
  fi

  local -a args=(--mode "$mode" --skills-root "$SKILLS_SRC" --rules-src "$AGENTS_SNIPPET")
  if [[ "$is_global" -eq 1 ]]; then
    args+=(--global)
  else
    args+=(--dest "$base_root")
  fi
  if [[ "$allow_replace" -eq 1 ]]; then
    args+=(--update)
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    args+=(--dry-run)
  fi

  local out
  out="$(bash "$PLUGIN_INSTALLER" "${args[@]}")"
  [[ -n "$out" ]] && printf '%s\n' "$out"
  case "$out" in
    skip\ *|*$'\nskip '*) PLUGIN_INSTALLED=0 ;;
    *)                    PLUGIN_INSTALLED=1 ;;
  esac
}

install_shims_at() {
  local base_root="$1"
  local mode="$2"
  local allow_replace="$3"

  if [[ ! -d "$SHIMS_SRC/bin" || ! -d "$SHIMS_SRC/lib" ]]; then
    echo "Error: Source shims directory not found: $SHIMS_SRC" >&2
    exit 1
  fi

  local shims_dst="$base_root/.hstack/shims"
  if [[ "$SHIMS_SRC" == "$shims_dst" || ( ! -L "$shims_dst" && "$SHIMS_SRC" -ef "$shims_dst" ) ]]; then
    echo "skip  $shims_dst (matches source shims directory)"
    return 1
  elif [[ "$mode" == "symlink" && -L "$shims_dst" && "$(readlink "$shims_dst")" == "$SHIMS_SRC" ]]; then
    echo "ok    $shims_dst (up to date)"
  elif [[ -e "$shims_dst" || -L "$shims_dst" ]]; then
    if [[ "$allow_replace" -eq 0 ]]; then
      echo "skip  $shims_dst (already exists; use --update or --force to overwrite)"
    elif [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] update $shims_dst ($mode -> $SHIMS_SRC)"
    else
      rm -rf "$shims_dst"
      mkdir -p "$(dirname "$shims_dst")"
      if [[ "$mode" == "copy" ]]; then
        cp -R "$SHIMS_SRC" "$shims_dst"
        echo "copy  $shims_dst"
      else
        ln -s "$SHIMS_SRC" "$shims_dst"
        echo "link  $shims_dst -> $SHIMS_SRC"
      fi
    fi
  elif [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] $mode $SHIMS_SRC -> $shims_dst"
  else
    mkdir -p "$(dirname "$shims_dst")"
    if [[ "$mode" == "copy" ]]; then
      cp -R "$SHIMS_SRC" "$shims_dst"
      echo "copy  $shims_dst"
    else
      ln -s "$SHIMS_SRC" "$shims_dst"
      echo "link  $shims_dst -> $SHIMS_SRC"
    fi
  fi
  echo "hint  Prepend shims to PATH: export PATH=\"$shims_dst/bin:\$PATH\""
  return 0
}

resolve_target_dirs() {
  local target="$1"
  local base_root="$2"
  local is_global="$3"

  RESOLVED_TARGET_DIRS=()
  case "$target" in
    agents)      RESOLVED_TARGET_DIRS=("$base_root/.agents/skills") ;;
    antigravity)
      if [[ "$is_global" -eq 1 ]]; then
        RESOLVED_TARGET_DIRS=("$HOME/.gemini/config/skills")
      else
        RESOLVED_TARGET_DIRS=("$base_root/.agents/skills")
      fi
      ;;
    claude)      RESOLVED_TARGET_DIRS=("$base_root/.claude/skills") ;;
    cursor)      RESOLVED_TARGET_DIRS=("$base_root/.cursor/skills") ;;
    codex)       RESOLVED_TARGET_DIRS=("$base_root/.codex/skills") ;;
    all)
      RESOLVED_TARGET_DIRS=(
        "$base_root/.agents/skills"
        "$base_root/.claude/skills"
        "$base_root/.cursor/skills"
        "$base_root/.codex/skills"
      )
      if [[ "$is_global" -eq 1 ]]; then
        RESOLVED_TARGET_DIRS+=("$HOME/.gemini/config/skills")
      fi
      ;;
    *)
      RESOLVED_TARGET_DIRS=("$target")
      ;;
  esac
}

run_install_target() {
  local is_global="$1"
  local dest_dir="$2"
  local target="$3"
  local mode="$4"
  local do_skills="$5"
  local do_shims="$6"
  local allow_replace="$7"
  local record_entry="$8"

  local base_root="$dest_dir"
  local scope="repo"
  local manifest_dest="$dest_dir"
  if [[ "$is_global" -eq 1 ]]; then
    base_root="$HOME"
    scope="global"
    manifest_dest="-"
  fi

  if [[ "$do_skills" -eq 1 ]]; then
    if [[ "$target" == "antigravity-plugin" ]]; then
      PLUGIN_INSTALLED=0
      install_antigravity_plugin "$base_root" "$is_global" "$mode" "$allow_replace"
      if [[ "$record_entry" -eq 1 && "$PLUGIN_INSTALLED" -eq 1 ]]; then
        record_manifest_entry "$scope" "$manifest_dest" "$target" "$mode" "skills"
      fi
    else
      resolve_target_dirs "$target" "$base_root" "$is_global"
      local installed_any=0
      for target_dir in "${RESOLVED_TARGET_DIRS[@]}"; do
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
        installed_any=1
        for skill_name in "${SKILL_NAMES[@]}"; do
          install_one_skill "$SKILLS_SRC/$skill_name" "$target_dir/$skill_name" "$mode" "$allow_replace"
        done
      done
      if [[ "$record_entry" -eq 1 && "$installed_any" -eq 1 ]]; then
        record_manifest_entry "$scope" "$manifest_dest" "$target" "$mode" "skills"
      fi
    fi
  fi

  if [[ "$do_shims" -eq 1 ]]; then
    if install_shims_at "$base_root" "$mode" "$allow_replace"; then
      if [[ "$record_entry" -eq 1 ]]; then
        record_manifest_entry "$scope" "$manifest_dest" "-" "$mode" "shims"
      fi
    fi
  fi
}

if [[ "$UPDATE_ALL" -eq 1 ]]; then
  if [[ ! -f "$MANIFEST_FILE" ]]; then
    echo "info  No recorded installs found at $MANIFEST_FILE."
    echo "hint  Install once with --global or --dest <repo> (or run --update with explicit flags)."
    exit 0
  fi

  entries_found=0
  while IFS=$'\t' read -r m_scope m_dest m_target m_mode m_comp || [[ -n "${m_scope:-}" ]]; do
    [[ -z "${m_scope:-}" || "${m_scope:0:1}" == "#" ]] && continue
    entries_found=1

    is_global=0
    dest_path="$m_dest"
    if [[ "$m_scope" == "global" ]]; then
      is_global=1
      dest_path="$HOME"
    elif [[ ! -d "$m_dest" ]]; then
      echo "warn  skip missing repo $m_dest ($m_comp)" >&2
      continue
    fi

    do_skills=0
    do_shims=0
    case "$m_comp" in
      skills)       do_skills=1 ;;
      shims)        do_shims=1 ;;
      skills+shims) do_skills=1; do_shims=1 ;;
      *)
        echo "warn  skip unknown manifest component '$m_comp' for $m_scope $m_dest" >&2
        continue
        ;;
    esac

    if [[ "$m_mode" != "copy" && "$m_mode" != "symlink" ]]; then
      echo "warn  skip invalid manifest mode '$m_mode' for $m_scope $m_dest" >&2
      continue
    fi

    if [[ "$is_global" -eq 1 ]]; then
      echo "==> Updating global ($m_comp, target=$m_target, mode=$m_mode)"
    else
      echo "==> Updating repo $dest_path ($m_comp, target=$m_target, mode=$m_mode)"
    fi
    run_install_target "$is_global" "$dest_path" "$m_target" "$m_mode" "$do_skills" "$do_shims" 1 0
  done < "$MANIFEST_FILE"

  if [[ "$entries_found" -eq 0 ]]; then
    echo "info  No recorded installs found in $MANIFEST_FILE."
  fi
  exit 0
fi

if [[ -e "$DEST_DIR" && ! -d "$DEST_DIR" ]]; then
  echo "Error: --dest exists and is not a directory: $DEST_DIR" >&2
  exit 2
fi

if [[ -d "$DEST_DIR" ]]; then
  DEST_DIR="$(cd "$DEST_DIR" && pwd)"
fi

ALLOW_REPLACE=0
if [[ "$FORCE" -eq 1 || "$UPDATE_MODE" -eq 1 ]]; then
  ALLOW_REPLACE=1
fi

DO_SKILLS=1
if [[ "$SHIMS_ONLY" -eq 1 ]]; then
  DO_SKILLS=0
fi

run_install_target "$GLOBAL_MODE" "$DEST_DIR" "$TARGET" "$INSTALL_MODE" "$DO_SKILLS" "$INSTALL_SHIMS" "$ALLOW_REPLACE" 1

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
        if [[ "$UPDATE_MODE" -eq 1 ]]; then
          echo "skip  $cfg_dst (preserved during --update)"
        else
          echo "skip  $cfg_dst (already exists; use --force to overwrite)"
        fi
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
