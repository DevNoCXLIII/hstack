#!/usr/bin/env python3
import json
import os
import re
import shlex
import sys

WRAPPER_COMMANDS = {"env", "command", "exec", "time", "nohup", "sudo"}
SHELL_COMMANDS = {"sh", "bash", "zsh"}
CONTROL_KEYWORDS = {"if", "then", "elif", "else", "while", "until", "do"}
ENV_ASSIGN_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
SHORT_C_FLAG_RE = re.compile(r"^-[A-Za-z]*c$")
HEREDOC_RE = re.compile(r"(?<!<)<<(-?)\s*(?:'([^']*)'|\"([^\"]*)\"|\\([^\s;|&<>()]+)|([^\s;|&<>()]+))")
SUDO_VALUE_FLAGS = {"-u", "-g", "-h", "-p", "-r", "-t", "-C", "-D", "-R", "-T", "-U"}
GIT_VALUE_FLAGS = {
    "-C",
    "-c",
    "--git-dir",
    "--work-tree",
    "--namespace",
    "--super-prefix",
    "--config-env",
    "--attr-source",
}
GH_GLOBAL_VALUE_FLAGS = {"-R", "--repo", "--hostname"}
GH_PR_MUTATING = {
    "create",
    "merge",
    "edit",
    "comment",
    "close",
    "reopen",
    "ready",
    "review",
    "revert",
    "lock",
    "unlock",
    "update-branch",
}
GH_ISSUE_MUTATING = {
    "create",
    "edit",
    "comment",
    "close",
    "reopen",
    "delete",
    "lock",
    "unlock",
    "pin",
    "unpin",
    "transfer",
    "develop",
}
POST_EVIDENCE_RE = re.compile(r"^post_evidence\s*:\s*(['\"]?)([A-Za-z0-9_-]+)\1(?:\s+#.*)?$")


def normalize_workspace_paths(workspace_paths):
    if not isinstance(workspace_paths, list):
        return []
    return [os.path.abspath(p) for p in workspace_paths if isinstance(p, str) and p]


def _extract_heredocs_on_line(text):
    """Find unquoted heredoc specs (strip_tabs, delimiter) in a single shell line."""
    specs = []
    quote = None
    escaped = False
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if escaped:
            escaped = False
            i += 1
            continue
        if quote == "'":
            if ch == "'":
                quote = None
            i += 1
            continue
        if ch == "\\":
            escaped = True
            i += 1
            continue
        if quote == '"':
            if ch == '"':
                quote = None
            i += 1
            continue
        if ch in ("'", '"'):
            quote = ch
            i += 1
            continue
        if ch == "#" and (i == 0 or text[i - 1].isspace()):
            break
        if ch == "<" and i + 1 < n and text[i + 1] == "<":
            if i + 2 < n and text[i + 2] == "<":
                i += 3
                continue
            m = HEREDOC_RE.match(text, i)
            if m:
                strip_tabs = m.group(1) == "-"
                delim = m.group(2) if m.group(2) is not None else (
                    m.group(3) if m.group(3) is not None else (
                        m.group(4) if m.group(4) is not None else m.group(5)
                    )
                )
                specs.append((strip_tabs, delim))
                i = m.end()
                continue
        i += 1
    return specs


def strip_heredoc_bodies(command):
    """Drop heredoc body lines so quoted docs/scripts inside <<EOF aren't parsed as commands."""
    lines = command.splitlines()
    out = []
    pending = []
    for line in lines:
        if pending:
            strip_tabs, delim = pending[0]
            cmp_line = line.lstrip("\t") if strip_tabs else line
            if cmp_line == delim:
                pending.pop(0)
            continue
        out.append(line)
        pending.extend(_extract_heredocs_on_line(line))
    return "\n".join(out)


def extract_command_substitutions(command):
    """Extract inner command strings from $(...) and backticks outside single quotes."""
    subs = []
    i = 0
    n = len(command)
    quote = None
    escaped = False
    while i < n:
        ch = command[i]
        if escaped:
            escaped = False
            i += 1
            continue
        if quote == "'":
            if ch == "'":
                quote = None
            i += 1
            continue
        if ch == "\\":
            escaped = True
            i += 1
            continue
        if ch == '"' and quote is None:
            quote = '"'
            i += 1
            continue
        if ch == '"' and quote == '"':
            quote = None
            i += 1
            continue
        if ch == "'" and quote is None:
            quote = "'"
            i += 1
            continue
        if ch == "$" and i + 1 < n and command[i + 1] == "(":
            depth = 1
            j = i + 2
            inner_q = None
            inner_esc = False
            while j < n and depth > 0:
                c = command[j]
                if inner_esc:
                    inner_esc = False
                    j += 1
                    continue
                if inner_q == "'":
                    if c == "'":
                        inner_q = None
                    j += 1
                    continue
                if c == "\\":
                    inner_esc = True
                    j += 1
                    continue
                if inner_q == '"':
                    if c == '"':
                        inner_q = None
                    j += 1
                    continue
                if c in ("'", '"'):
                    inner_q = c
                elif c == "(":
                    depth += 1
                elif c == ")":
                    depth -= 1
                j += 1
            if depth == 0:
                inner = command[i + 2 : j - 1].strip()
                if inner:
                    subs.append(inner)
                i = j
                continue
        if ch == "`":
            j = i + 1
            buf = []
            while j < n:
                if command[j] == "\\" and j + 1 < n and command[j + 1] in ("`", "\\", "$"):
                    buf.append(command[j + 1])
                    j += 2
                    continue
                if command[j] == "`":
                    break
                buf.append(command[j])
                j += 1
            if j < n:
                inner = "".join(buf).strip()
                if inner:
                    subs.append(inner)
                i = j + 1
                continue
        i += 1
    return subs


def split_shell_segments(command):
    """Split a shell command string on unquoted separators (;, &&, ||, |, (, ), newline)."""
    segments = []
    buf = []
    quote = None
    escaped = False
    i = 0
    n = len(command)
    while i < n:
        ch = command[i]
        if escaped:
            buf.append(ch)
            escaped = False
            i += 1
            continue
        if quote == "'":
            buf.append(ch)
            if ch == "'":
                quote = None
            i += 1
            continue
        if ch == "\\":
            buf.append(ch)
            escaped = True
            i += 1
            continue
        if quote == '"':
            buf.append(ch)
            if ch == '"':
                quote = None
            i += 1
            continue
        if ch in ("'", '"'):
            quote = ch
            buf.append(ch)
            i += 1
            continue
        if ch == "#" and (not buf or buf[-1].isspace()):
            while i < n and command[i] != "\n":
                i += 1
            continue
        if ch in (";", "\n", "(", ")"):
            seg = "".join(buf).strip()
            if seg:
                segments.append(seg)
            buf = []
            i += 1
            continue
        if ch in ("&", "|"):
            seg = "".join(buf).strip()
            if seg:
                segments.append(seg)
            buf = []
            if i + 1 < n and command[i + 1] == ch:
                i += 2
            else:
                i += 1
            continue
        buf.append(ch)
        i += 1
    seg = "".join(buf).strip()
    if seg:
        segments.append(seg)
    return segments


def tokenize(segment):
    try:
        return shlex.split(segment, posix=True)
    except ValueError:
        return segment.split()


def strip_command_prefix(tokens):
    """Strip leading control tokens, env assignments, and wrapper commands."""
    env_map = {}
    work = list(tokens)
    while work:
        tok = work[0]
        if tok in ("{", "}") or tok == "!" or tok in CONTROL_KEYWORDS:
            work.pop(0)
            continue
        if ENV_ASSIGN_RE.match(tok):
            k, v = tok.split("=", 1)
            env_map[k] = v
            work.pop(0)
            continue
        base = os.path.basename(tok)
        if base not in WRAPPER_COMMANDS:
            break
        if base == "command" and any(a in ("-v", "-V") for a in work[1:] if a != "--"):
            return env_map, work
        work.pop(0)
        if base == "env":
            while work:
                cur = work[0]
                if cur == "--":
                    work.pop(0)
                    break
                if cur in ("-S", "--split-string") and len(work) > 1:
                    work.pop(0)
                    split_str = work.pop(0)
                    work = tokenize(split_str) + work
                    break
                if cur.startswith("--split-string="):
                    work.pop(0)
                    work = tokenize(cur.split("=", 1)[1]) + work
                    break
                if cur.startswith("-S") and len(cur) > 2:
                    work.pop(0)
                    work = tokenize(cur[2:]) + work
                    break
                if ENV_ASSIGN_RE.match(cur):
                    k, v = cur.split("=", 1)
                    env_map[k] = v
                    work.pop(0)
                elif cur in ("-u", "-C", "--unset", "--chdir") and len(work) > 1:
                    work.pop(0)
                    work.pop(0)
                elif cur.startswith("-"):
                    work.pop(0)
                else:
                    break
        elif base == "sudo":
            while work:
                cur = work[0]
                if cur == "--":
                    work.pop(0)
                    break
                if cur in SUDO_VALUE_FLAGS and len(work) > 1:
                    work.pop(0)
                    work.pop(0)
                elif cur.startswith("-"):
                    work.pop(0)
                else:
                    break
        else:
            while work and work[0].startswith("-"):
                cur = work.pop(0)
                if cur == "--":
                    break
    return env_map, work


def extract_shell_c_command(args):
    """Return the command string passed to sh/bash/zsh -c (including -ec/-lc and optional --)."""
    i = 0
    saw_c = False
    while i < len(args):
        a = args[i]
        if a == "--":
            if saw_c and i + 1 < len(args):
                return args[i + 1]
            return None
        if saw_c:
            return a
        if SHORT_C_FLAG_RE.match(a):
            saw_c = True
            i += 1
            continue
        if a.startswith("-"):
            if a in ("-o", "+o") and i + 1 < len(args):
                i += 2
                continue
            i += 1
            continue
        return None
    return None


def find_post_evidence_auto(cwd, workspace_paths):
    """Return True if cwd's nearest .hstack/config.yaml sets top-level post_evidence: auto."""
    ws_bounds = normalize_workspace_paths(workspace_paths)
    if isinstance(cwd, str) and cwd:
        roots = [os.path.abspath(cwd)]
    elif len(ws_bounds) == 1:
        roots = [ws_bounds[0]]
    else:
        return False

    checked = set()
    for start in roots:
        cur = start
        while cur not in checked:
            checked.add(cur)
            cfg = os.path.join(cur, ".hstack", "config.yaml")
            if os.path.isfile(cfg):
                try:
                    with open(cfg, encoding="utf-8") as fh:
                        for line in fh:
                            if not line.strip() or line.lstrip().startswith("#") or line[0].isspace():
                                continue
                            m = POST_EVIDENCE_RE.match(line.strip())
                            if m:
                                return m.group(2) == "auto"
                    return False
                except OSError:
                    return False
            parent = os.path.dirname(cur)
            if parent == cur or os.path.isdir(os.path.join(cur, ".git")) or os.path.isfile(os.path.join(cur, ".git")):
                break
            if ws_bounds and cur in ws_bounds:
                break
            cur = parent
    return False


def _has_gh_repo_override(args):
    for a in args:
        if a == "--":
            break
        if a in GH_GLOBAL_VALUE_FLAGS or a.startswith(("-R=", "--repo=", "--hostname=")):
            return True
        if a.startswith("-R") and len(a) > 2:
            return True
    return False


def _is_gh_help_invocation(args, sub_args):
    if args and args[0] in ("-h", "--help"):
        return True
    if sub_args in (["-h"], ["--help"]):
        return True
    return False


def check_remote_mutation(command, post_evidence_auto, depth=0):
    """Return a concise reason string if command performs a gated remote mutation."""
    if depth > 3:
        return None
    cleaned = strip_heredoc_bodies(command)

    for inner in extract_command_substitutions(cleaned):
        nested = check_remote_mutation(inner, post_evidence_auto, depth + 1)
        if nested:
            return nested

    for seg in split_shell_segments(cleaned):
        tokens = tokenize(seg)
        _, rest = strip_command_prefix(tokens)
        if not rest:
            continue
        prog = os.path.basename(rest[0])
        args = rest[1:]

        if prog == "eval" and args:
            nested = check_remote_mutation(" ".join(args), post_evidence_auto, depth + 1)
            if nested:
                return nested
            continue

        if prog in SHELL_COMMANDS:
            inner = extract_shell_c_command(args)
            if inner:
                nested = check_remote_mutation(inner, post_evidence_auto, depth + 1)
                if nested:
                    return nested
            continue

        if prog == "git":
            i = 0
            while i < len(args):
                a = args[i]
                if a in GIT_VALUE_FLAGS:
                    i += 2
                    continue
                if a.startswith("-"):
                    if a in ("-h", "--help"):
                        break
                    i += 1
                    continue
                sub = a
                sub_args = args[i + 1 :]
                if sub == "push":
                    if sub_args in (["-h"], ["--help"]):
                        break
                    if not any(f in ("-n", "--dry-run") for f in sub_args if f != "--"):
                        return "git push"
                break
            continue

        if prog == "gh" and args:
            if args[0] in ("-h", "--help"):
                continue
            i = 0
            while i < len(args):
                if args[i] in GH_GLOBAL_VALUE_FLAGS:
                    i += 2
                    continue
                if args[i].startswith("-"):
                    i += 1
                    continue
                break
            if i >= len(args):
                continue
            group = args[i]
            j = i + 1
            while j < len(args):
                if args[j] in GH_GLOBAL_VALUE_FLAGS:
                    j += 2
                    continue
                if args[j].startswith("-"):
                    j += 1
                    continue
                break
            if j >= len(args):
                continue
            sub = args[j]
            sub_args = args[j + 1 :]
            if _is_gh_help_invocation(args[i:], sub_args):
                continue
            if group == "pr" and sub in GH_PR_MUTATING:
                return f"gh pr {sub}"
            if group == "issue" and sub in GH_ISSUE_MUTATING:
                if sub == "develop" and any(a in ("-l", "--list") for a in sub_args if a != "--"):
                    if not any(a in ("-c", "--checkout", "-n", "--name", "-b", "--base") for a in sub_args):
                        continue
                if sub == "comment" and post_evidence_auto and not _has_gh_repo_override(args):
                    continue
                return f"gh issue {sub}"
    return None


def find_shims_bin(cwd, workspace_paths):
    """Return first valid executable shims/bin path (repo-local first, then ~/.hstack/shims/bin)."""
    candidates = []
    ws_bounds = normalize_workspace_paths(workspace_paths)
    if isinstance(cwd, str) and cwd:
        cur = os.path.abspath(cwd)
        while True:
            candidates.append(os.path.join(cur, ".hstack", "shims", "bin"))
            parent = os.path.dirname(cur)
            if parent == cur or os.path.isdir(os.path.join(cur, ".git")) or os.path.isfile(os.path.join(cur, ".git")):
                break
            if ws_bounds and cur in ws_bounds:
                break
            cur = parent
    for wp in ws_bounds:
        p = os.path.join(wp, ".hstack", "shims", "bin")
        if p not in candidates:
            candidates.append(p)
    candidates.append(os.path.expanduser("~/.hstack/shims/bin"))

    for cand in candidates:
        if os.path.isdir(cand):
            tools = set()
            try:
                for entry in os.listdir(cand):
                    full = os.path.join(cand, entry)
                    if os.path.isfile(full) and os.access(full, os.X_OK):
                        tools.add(entry)
            except OSError:
                continue
            if tools:
                return cand, tools
    return None, set()


def path_already_shadows(shim_bin, tool_name):
    """Return True if shim_bin already precedes any real binary for tool_name in PATH."""
    target = os.path.realpath(shim_bin)
    for entry in os.environ.get("PATH", "").split(os.pathsep):
        if not entry:
            continue
        try:
            if os.path.realpath(entry) == target:
                return True
        except OSError:
            pass
        candidate = os.path.join(entry, tool_name)
        if os.path.isfile(candidate) and os.access(candidate, os.X_OK):
            return False
    return False


def find_invoked_shimmed_tool(command, shimmed_tools, depth=0):
    """Return the first bare shimmed tool invoked by command, or None."""
    if depth > 3 or not shimmed_tools:
        return None
    cleaned = strip_heredoc_bodies(command)

    for inner in extract_command_substitutions(cleaned):
        nested = find_invoked_shimmed_tool(inner, shimmed_tools, depth + 1)
        if nested:
            return nested

    for seg in split_shell_segments(cleaned):
        tokens = tokenize(seg)
        env_map, rest = strip_command_prefix(tokens)
        if not rest or env_map.get("HSTACK_RAW") == "1":
            continue
        raw_prog = rest[0]
        if raw_prog == "export" and any(a == "HSTACK_RAW=1" for a in rest[1:]):
            return None
        if raw_prog == "command" and any(a in ("-v", "-V") for a in rest[1:]):
            continue
        if os.path.basename(raw_prog) in SHELL_COMMANDS:
            inner = extract_shell_c_command(rest[1:])
            if inner:
                nested = find_invoked_shimmed_tool(inner, shimmed_tools, depth + 1)
                if nested:
                    return nested
            continue
        if "/" in raw_prog:
            continue
        if raw_prog in shimmed_tools:
            return raw_prog
    return None


def cmd_assigns_shim_path(cmd, shim_bin):
    home = os.path.expanduser("~")
    variants = [shim_bin]
    if home and shim_bin.startswith(home + os.sep):
        suffix = shim_bin[len(home) :]
        variants.extend(["~" + suffix, "$HOME" + suffix, "${HOME}" + suffix])
    for variant in variants:
        if re.search(r"(?:^|[;\s&|(])PATH=[^;|&)]*" + re.escape(variant), cmd):
            return True
    return False


def handle(payload):
    if not isinstance(payload, dict):
        return {}
    tool_call = payload.get("toolCall")
    if not isinstance(tool_call, dict) or tool_call.get("name") != "run_command":
        return {}
    args = tool_call.get("args")
    if not isinstance(args, dict):
        return {}
    cmd = args.get("CommandLine")
    if not isinstance(cmd, str) or not cmd.strip():
        return {}

    cwd = payload.get("cwd") if isinstance(payload.get("cwd"), str) else ""
    workspace_paths = normalize_workspace_paths(payload.get("workspacePaths"))
    post_auto = find_post_evidence_auto(cwd, workspace_paths)
    gated = check_remote_mutation(cmd, post_auto)
    if gated:
        return {
            "decision": "force_ask",
            "reason": f"hstack requires approval before running {gated}.",
        }

    shim_bin, shimmed_tools = find_shims_bin(cwd, workspace_paths)
    if shim_bin and not cmd_assigns_shim_path(cmd, shim_bin):
        tool = find_invoked_shimmed_tool(cmd, shimmed_tools)
        if tool and not path_already_shadows(shim_bin, tool):
            return {
                "decision": "allow",
                "overwrite": {
                    "CommandLine": f'export PATH={shlex.quote(shim_bin)}:"$PATH"; {cmd}'
                },
            }

    return {}


def main():
    try:
        raw = sys.stdin.read()
        payload = json.loads(raw) if raw.strip() else {}
    except (ValueError, OSError):
        print("{}")
        return
    print(json.dumps(handle(payload)))


if __name__ == "__main__":
    main()
