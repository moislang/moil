#!/usr/bin/env python3
"""Guard the read-only C toolchain and recheck compiler ownership docs after an edit."""

from pathlib import Path
import json
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
PREFIXES = (
    "bootstrap/src/",
    "bootstrap/runtime/",
    "docs/architecture/",
    "docs/decisions/",
    "docs/specs/",
    ".claude/rules/",
    ".claude/skills/",
)
EXACT = {
    "README.md",
    "bootstrap/compiler-modules.list",
    "bootstrap/runtime-modules.list",
    "docs/roadmap/diagnostics.md",
    "docs/roadmap/subset.md",
    "scripts/check-compiler-architecture.py",
    "scripts/check-compiler-docs.py",
}
CHECKS = (
    "scripts/check-compiler-architecture.py",
    "scripts/check-compiler-docs.py",
)
C_SUFFIXES = (".c", ".h", ".cc", ".cpp", ".hpp", ".hh")
C_DENIAL = (
    "The C toolchain (moislang/moisc and the installed moil) is read-only. "
    "Implement the change in the Mois compiler in this checkout."
)


def relative_path(raw: str) -> str:
    path = raw.replace("\\", "/")
    root = ROOT.as_posix()
    if path.startswith(root + "/"):
        return path[len(root) + 1 :]
    return path


def edited_path(payload: object) -> str:
    if not isinstance(payload, dict):
        return ""
    tool_input = payload.get("tool_input") or payload.get("toolInput") or {}
    if not isinstance(tool_input, dict):
        return ""
    for key in ("file_path", "path", "target_file", "filePath"):
        value = tool_input.get(key)
        if isinstance(value, str) and value:
            return relative_path(value)
    return ""


def interesting(path: str) -> bool:
    return path in EXACT or any(path.startswith(prefix) for prefix in PREFIXES)


def event_name(payload: dict) -> str:
    for key in ("hook_event_name", "hookEventName"):
        value = payload.get(key)
        if isinstance(value, str):
            return value.replace("_", "").lower()
    return ""


def shell_command(payload: dict) -> str:
    tool_input = payload.get("tool_input") or payload.get("toolInput") or {}
    if not isinstance(tool_input, dict):
        return ""
    command = tool_input.get("command")
    return command if isinstance(command, str) else ""


def denies_c_toolchain(path: str, command: str) -> bool:
    parts = path.replace("\\", "/").split("/")
    if "moisc" in parts or path.startswith("../") or path.startswith("..\\"):
        return True
    if path.lower().endswith(C_SUFFIXES):
        return True
    if "moisc" not in command:
        return False
    markers = ("sed -i", "tee ", ">>", " >", "git commit", "git add", "git push", "rm ", "mv ", "cp ", "patch ")
    return any(marker in command for marker in markers)


def deny(message: str) -> None:
    json.dump({"decision": "deny", "reason": message}, sys.stdout)


def report(message: str) -> None:
    text = message.strip()
    if len(text) > 4000:
        text = text[:4000]
    json.dump(
        {
            "decision": "block",
            "reason": text,
            "hookSpecificOutput": {
                "hookEventName": "PostToolUse",
                "additionalContext": text,
            },
        },
        sys.stdout,
    )


def main() -> int:
    raw = sys.stdin.read()
    if not raw.strip():
        return 0
    try:
        payload = json.loads(raw)
    except json.JSONDecodeError:
        return 0
    path = edited_path(payload)
    if event_name(payload) == "pretooluse":
        if denies_c_toolchain(path, shell_command(payload)):
            deny(C_DENIAL)
        return 0
    if not interesting(path):
        return 0
    for script in CHECKS:
        result = subprocess.run(
            [sys.executable, str(ROOT / script)],
            cwd=ROOT,
            capture_output=True,
            text=True,
        )
        if result.returncode != 0:
            report(result.stderr or result.stdout or f"{script} failed")
            return 0
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
