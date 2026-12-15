#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ROOT_DIR="$DEFAULT_ROOT"
JSON_MODE=0

usage() {
  cat <<'EOF'
Usage: validate-skills.sh [--root <dir>] [--json] [-h|--help]

Validate hstack repository compliance against agentskills.io and repo invariants:
  - skills/*/SKILL.md frontmatter (name matches dir, [a-z0-9-], <=64 chars; description <=1024)
  - Line budgets (SKILL.md <=150 lines, references/*.md <=80 lines)
  - Relative Markdown links and <img> sources resolve on disk
  - Zero vendor-locked API names or stale removed config keys
  - Canonical 8-key .hstack/config.yaml parity with docs/ARCHITECTURE.md
  - Bundled hstack-setup workflow matches the AGENTS.md snippet

Options:
  --root <dir>   Repository root to validate (default: repo containing this script)
  --json         Emit machine-readable JSON only to stdout
  -h, --help     Show this help message and exit

Exit codes:
  0  All checks passed
  1  One or more validation errors found
  2  Invalid arguments or missing target directory

Examples:
  ./scripts/validate-skills.sh
  ./scripts/validate-skills.sh --json
  ./scripts/validate-skills.sh --root /path/to/hstack
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --json)
      JSON_MODE=1
      shift
      ;;
    --root)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: --root requires a directory path. Run 'validate-skills.sh --help' for usage." >&2
        exit 2
      fi
      ROOT_DIR="$2"
      shift 2
      ;;
    --root=*)
      ROOT_DIR="${1#--root=}"
      if [[ -z "$ROOT_DIR" ]]; then
        echo "Error: --root requires a directory path. Run 'validate-skills.sh --help' for usage." >&2
        exit 2
      fi
      shift
      ;;
    -*)
      echo "Error: Unknown option '$1'. Run 'validate-skills.sh --help' for usage." >&2
      exit 2
      ;;
    *)
      echo "Error: Unexpected argument '$1'. Run 'validate-skills.sh --help' for usage." >&2
      exit 2
      ;;
  esac
done

if [[ ! -d "$ROOT_DIR" ]]; then
  echo "Error: Target root directory not found: $ROOT_DIR. Run 'validate-skills.sh --help' for usage." >&2
  exit 2
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "Error: python3 is required to run validate-skills.sh." >&2
  exit 2
fi

exec python3 - "$ROOT_DIR" "$JSON_MODE" <<'PY'
import json
import os
import re
import sys

root = os.path.abspath(sys.argv[1])
json_mode = sys.argv[2] == "1"

MAX_SKILL_LINES = 150
MAX_REF_LINES = 80
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
EXPECTED_KEYS = {
    "gate",
    "rigor",
    "surfaces",
    "concurrency",
    "tracker",
    "post_evidence",
    "models",
    "verifiers",
}
FORBIDDEN_TERMS = [
    "invoke_subagent",
    "delegate_task",
    "spawn_agent",
    "poteto-agent",
    "t3_thread",
    "claude_agent",
    "step_gate",
    "isolate_tickets",
    "critic_subagent",
    "spec_label",
    "ticket_label",
    "tracker.provider",
]


def read_utf8(abs_path, rel_path, errors):
    """Read a UTF-8 file safely, recording a structured error instead of crashing."""
    try:
        with open(abs_path, encoding="utf-8") as fh:
            return fh.read()
    except UnicodeDecodeError as exc:
        errors.append(f"{rel_path}: invalid UTF-8 encoding ({exc})")
        return None


def parse_frontmatter(text):
    """Extract simple YAML frontmatter key/value pairs using PyYAML or stdlib fallback."""
    match = re.match(r"^---\r?\n(.*?)\r?\n---\r?\n", text, re.S)
    if not match:
        return None, "missing or malformed YAML frontmatter block"
    raw = match.group(1)
    try:
        import yaml  # type: ignore

        data = yaml.safe_load(raw)
        if not isinstance(data, dict):
            return None, "frontmatter must be a YAML mapping"
        parsed = {}
        for k, v in data.items():
            key = str(k)
            if key in ("name", "description") and v is not None and not isinstance(v, str):
                return None, f"frontmatter field '{key}' must be a string"
            parsed[key] = "" if v is None else str(v)
        return parsed, None
    except ImportError:
        data = {}
        for line in raw.splitlines():
            stripped = line.strip()
            if not stripped or stripped.startswith("#"):
                continue
            if ":" not in line:
                return None, f"invalid frontmatter line: {line}"
            k, v = line.split(":", 1)
            key = k.strip()
            val = v.strip()
            if key in ("name", "description") and val and val[0] in ("[", "{"):
                return None, f"frontmatter field '{key}' must be a string"
            if len(val) >= 2 and val[0] == val[-1] and val[0] in ("'", '"'):
                val = val[1:-1]
            else:
                val = re.sub(r"\s+#.*$", "", val).rstrip()
            data[key] = val
        return data, None
    except Exception as exc:  # noqa: BLE001
        return None, f"frontmatter YAML error: {exc}"


NON_STRING_SCALAR_RE = re.compile(
    r"^(true|false|yes|no|on|off|null|~|[+-]?(\d+\.?\d*|\.\d+))$", re.I
)


def _strip_yaml_comment(text):
    """Strip # comment outside single or double quotes."""
    in_quote = None
    for idx, ch in enumerate(text):
        if ch in ("'", '"') and (idx == 0 or text[idx - 1] != "\\"):
            if in_quote is None:
                in_quote = ch
            elif in_quote == ch:
                in_quote = None
        elif ch == "#" and in_quote is None and (idx == 0 or text[idx - 1].isspace()):
            return text[:idx]
    return text


def _valid_yaml_scalar_str(raw):
    """Return True if raw YAML scalar text represents a non-empty string."""
    s = raw.strip()
    if not s or s[0] in ("[", "{"):
        return False
    if len(s) >= 2 and s[0] == s[-1] and s[0] in ("'", '"'):
        return bool(s[1:-1].strip())
    return not NON_STRING_SCALAR_RE.match(s)


def _valid_model_spec(val):
    """Return True for a non-empty string or non-empty list of non-empty strings."""
    if isinstance(val, str):
        return bool(val.strip())
    if isinstance(val, list) and len(val) > 0:
        return all(isinstance(item, str) and bool(item.strip()) for item in val)
    return False


def parse_yaml_top_keys(text):
    """Parse canonical config YAML and validate nested models mapping or fallback lists."""
    try:
        import yaml  # type: ignore

        data = yaml.safe_load(text)
        if not isinstance(data, dict):
            return None, "expected a YAML mapping at document root"
        if "models" in data:
            models = data["models"]
            if not isinstance(models, dict):
                return None, "field 'models' must be a mapping with 'worker' and 'critic'"
            for sub in ("worker", "critic"):
                if not _valid_model_spec(models.get(sub)):
                    return None, f"models.{sub} must be a non-empty string or non-empty list of strings"
        return set(str(k) for k in data.keys()), None
    except ImportError:
        keys = set()
        models_values = {}
        current_top = None
        current_model_sub = None
        for line in text.splitlines():
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            if "\t" in line:
                return None, "tabs are invalid in YAML indentation"
            if line[0] != " " and not line.startswith("-"):
                current_model_sub = None
                if ":" not in line:
                    return None, f"invalid top-level YAML line: {line}"
                k, v = line.split(":", 1)
                current_top = k.strip()
                keys.add(current_top)
                if current_top == "models" and _strip_yaml_comment(v).strip():
                    return None, "field 'models' must be a mapping with 'worker' and 'critic'"
            elif current_top == "models" and line[0] == " ":
                stripped = _strip_yaml_comment(line).strip()
                if not stripped:
                    continue
                if stripped == "-" or stripped.startswith("- "):
                    if current_model_sub is None:
                        return None, "unexpected list item under models"
                    item = stripped[1:].strip()
                    if not _valid_yaml_scalar_str(item):
                        return None, f"models.{current_model_sub} must be a non-empty string or non-empty list of strings"
                    models_values[current_model_sub].append(item)
                elif ":" in stripped:
                    sk, sv = stripped.split(":", 1)
                    sub = sk.strip()
                    sub_val = sv.strip()
                    current_model_sub = None
                    if not sub_val:
                        models_values[sub] = []
                        current_model_sub = sub
                    elif sub_val.startswith("["):
                        if not sub_val.endswith("]"):
                            return None, f"models.{sub} has malformed flow list"
                        inner = sub_val[1:-1].strip()
                        if not inner:
                            return None, f"models.{sub} must be a non-empty string or non-empty list of strings"
                        items = [part.strip() for part in inner.split(",")]
                        if not all(_valid_yaml_scalar_str(it) for it in items):
                            return None, f"models.{sub} must be a non-empty string or non-empty list of strings"
                        models_values[sub] = items
                    else:
                        if not _valid_yaml_scalar_str(sub_val):
                            return None, f"models.{sub} must be a non-empty string or non-empty list of strings"
                        models_values[sub] = sub_val
        if "models" in keys:
            for sub in ("worker", "critic"):
                val = models_values.get(sub)
                if val is None or (isinstance(val, list) and len(val) == 0):
                    return None, f"models.{sub} must be a non-empty string or non-empty list of strings"
        return keys, None
    except Exception as exc:  # noqa: BLE001
        return None, f"YAML parse error: {exc}"


errors = []
skills_summary = []

# 1 & 2. Validate skills/*/SKILL.md frontmatter and line budgets
skills_root = os.path.join(root, "skills")
if not os.path.isdir(skills_root):
    errors.append("Missing skills/ directory")
else:
    skill_dirs = sorted(
        d for d in os.listdir(skills_root) if os.path.isdir(os.path.join(skills_root, d))
    )
    if not skill_dirs:
        errors.append("No skill directories found under skills/")
    for folder in skill_dirs:
        skill_rel = os.path.join("skills", folder, "SKILL.md")
        skill_abs = os.path.join(root, skill_rel)
        if not os.path.isfile(skill_abs):
            errors.append(f"{skill_rel}: missing required SKILL.md")
            continue
        text = read_utf8(skill_abs, skill_rel, errors)
        if text is None:
            skills_summary.append({
                "name": folder,
                "path": skill_rel,
                "lines": 0,
                "description_length": 0,
                "ok": False,
            })
            continue
        line_count = len(text.splitlines())
        skill_errors = []
        if line_count > MAX_SKILL_LINES:
            skill_errors.append(f"{skill_rel}: {line_count} lines exceeds budget of {MAX_SKILL_LINES}")

        fm, fm_err = parse_frontmatter(text)
        if fm_err:
            skill_errors.append(f"{skill_rel}: {fm_err}")
            errors.extend(skill_errors)
            skills_summary.append({
                "name": folder,
                "path": skill_rel,
                "lines": line_count,
                "description_length": 0,
                "ok": False,
            })
            continue

        name = fm.get("name", "")
        desc = fm.get("description", "")
        if name != folder:
            skill_errors.append(f"{skill_rel}: frontmatter name '{name}' must match directory '{folder}'")
        if not NAME_RE.match(name) or len(name) > 64:
            skill_errors.append(f"{skill_rel}: invalid name '{name}' (must match ^[a-z0-9-]+$ and <= 64 chars)")
        if not desc.strip() or len(desc) > 1024:
            skill_errors.append(f"{skill_rel}: description must be non-empty and <= 1024 chars (got {len(desc)})")

        errors.extend(skill_errors)
        skills_summary.append({
            "name": name,
            "path": skill_rel,
            "lines": line_count,
            "description_length": len(desc),
            "ok": len(skill_errors) == 0,
        })

        refs_dir = os.path.join(skills_root, folder, "references")
        if os.path.isdir(refs_dir):
            for fn in sorted(os.listdir(refs_dir)):
                if fn.endswith(".md"):
                    ref_rel = os.path.join("skills", folder, "references", fn)
                    ref_text = read_utf8(os.path.join(root, ref_rel), ref_rel, errors)
                    if ref_text is None:
                        continue
                    ref_lines = len(ref_text.splitlines())
                    if ref_lines > MAX_REF_LINES:
                        errors.append(f"{ref_rel}: {ref_lines} lines exceeds budget of {MAX_REF_LINES}")

# 3 & 4. Walk repository files for links and forbidden/stale terms
files_scanned = 0
links_checked = 0
self_rel = os.path.normpath(os.path.join("scripts", "validate-skills.sh"))

for dirpath, dirnames, filenames in os.walk(root):
    dirnames[:] = sorted(d for d in dirnames if d != ".git")
    for fn in sorted(filenames):
        abs_path = os.path.join(dirpath, fn)
        rel_path = os.path.normpath(os.path.relpath(abs_path, root))
        if not rel_path.endswith((".md", ".yaml", ".yml", ".sh")):
            continue
        files_scanned += 1
        text = read_utf8(abs_path, rel_path, errors)
        if text is None:
            continue

        if rel_path != self_rel:
            for term in FORBIDDEN_TERMS:
                if term in text:
                    errors.append(f"{rel_path}: forbidden or stale term '{term}'")

        if rel_path.endswith(".md"):
            base_dir = os.path.dirname(abs_path)
            stripped = re.sub(r"```.*?```", "", text, flags=re.S)
            targets = re.findall(r"\[[^\]]+\]\(([^)]+)\)", stripped) + re.findall(
                r'<img\s+[^>]*src="([^"]+)"', stripped
            )
            for target in targets:
                if not target or target.startswith(("http://", "https://", "mailto:", "#")):
                    continue
                path_part = target.split("#", 1)[0].strip()
                if not path_part:
                    continue
                links_checked += 1
                resolved = os.path.normpath(os.path.join(base_dir, path_part))
                if not os.path.exists(resolved):
                    errors.append(f"{rel_path}: broken relative link '{target}'")

# 5. Canonical 8-key .hstack/config.yaml parity check
cfg_rel = os.path.join("templates", ".hstack", "config.yaml")
cfg_abs = os.path.join(root, cfg_rel)
if not os.path.isfile(cfg_abs):
    errors.append(f"Missing {cfg_rel}")
else:
    cfg_text = read_utf8(cfg_abs, cfg_rel, errors)
    if cfg_text is not None:
        cfg_keys, cfg_err = parse_yaml_top_keys(cfg_text)
        if cfg_err:
            errors.append(f"{cfg_rel}: {cfg_err}")
        elif cfg_keys != EXPECTED_KEYS:
            errors.append(f"{cfg_rel}: keys {sorted(cfg_keys)} != expected {sorted(EXPECTED_KEYS)}")

arch_rel = os.path.join("docs", "ARCHITECTURE.md")
arch_abs = os.path.join(root, arch_rel)
if not os.path.isfile(arch_abs):
    errors.append(f"Missing {arch_rel}")
else:
    arch_text = read_utf8(arch_abs, arch_rel, errors)
    if arch_text is not None:
        arch_block = re.search(r"```yaml\r?\n(.*?)\r?\n```", arch_text, re.S)
        if not arch_block:
            errors.append(f"{arch_rel}: missing canonical ```yaml config block")
        else:
            arch_keys, arch_err = parse_yaml_top_keys(arch_block.group(1))
            if arch_err:
                errors.append(f"{arch_rel}: YAML block error: {arch_err}")
            elif arch_keys != EXPECTED_KEYS:
                errors.append(f"{arch_rel}: YAML keys {sorted(arch_keys)} != expected {sorted(EXPECTED_KEYS)}")

# 6. Installed skills travel without the repository's templates directory.
snippet_rel = "templates/.hstack/AGENTS.snippet.md"
setup_rel = "skills/hstack-setup/SKILL.md"
if not os.path.isfile(os.path.join(root, snippet_rel)):
    errors.append(f"Missing {snippet_rel}")
elif not os.path.isfile(os.path.join(root, setup_rel)):
    errors.append(f"Missing {setup_rel}")
else:
    snippet = read_utf8(os.path.join(root, snippet_rel), snippet_rel, errors)
    setup = read_utf8(os.path.join(root, setup_rel), setup_rel, errors)
    if snippet is not None and setup is not None:
        if not snippet.strip() or f"```markdown\n{snippet.strip()}\n```" not in setup:
            errors.append(f"{setup_rel}: bundled workflow must match {snippet_rel}")

ok = len(errors) == 0

if json_mode:
    payload = {
        "ok": ok,
        "skills": skills_summary,
        "files_scanned": files_scanned,
        "links_checked": links_checked,
        "errors": errors,
    }
    print(json.dumps(payload, indent=2))
else:
    for skill in skills_summary:
        status = "SKILL OK" if skill["ok"] else "SKILL FAIL"
        print(
            f"{status}: {skill['path']} "
            f"(name={skill['name']}, lines={skill['lines']}, desc={skill['description_length']} chars)"
        )
    print(f"CHECKED: {len(skills_summary)} skills, {files_scanned} files, {links_checked} relative links")
    if ok:
        print("OK: All hstack validation checks passed.")
    else:
        print(f"FAIL: {len(errors)} validation error(s):", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)

sys.exit(0 if ok else 1)
PY
