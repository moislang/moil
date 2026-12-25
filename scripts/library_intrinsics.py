"""Lexical inventory shared by library validation and distribution staging."""

import re


HOST_CALLS = {
    "wallClock", "registryIO", "readChecked", "fileStat", "read_dir",
    "readBytes", "read_bytes", "write_bytes", "envChecked", "envChange",
    "stdinChecked", "stdoutWrite", "stderrWrite", "runProgram", "taskError",
    "vmSocket", "vmSocketRead", "vmAwait", "vmPayload", "vmPollTask",
    "vmCancel", "vmStatus", "vmPause", "vmShare", "vmSnapshot", "vmCurrent",
    "vmProgress", "vmLease", "vmRequire",
}
PORTABLE_CALLS = {"metaInspect", "codecWire", "codecWrite", "codecRead", "textBytes", "bytesText"}
TRIVIA = re.compile(r'//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\])*"', re.S)
DECLARATION = re.compile(r"\b(?:func|method)\s+\w+")
CALL = re.compile(r"(?<![\w.])(?:(Runtime|Console|Reflection)\s*\.\s*)?(\w+)\s*\(")


def directIntrinsics(text):
    code = DECLARATION.sub(" ", TRIVIA.sub(" ", text))
    names = set()
    for owner, method in CALL.findall(code):
        if owner:
            names.add(f"{owner}.{method}")
        elif method in HOST_CALLS or method in PORTABLE_CALLS:
            names.add(method)
    return names


def hostCalls(text):
    return {call for call in directIntrinsics(text)
            if call in HOST_CALLS or call.startswith(("Runtime.", "Console."))}


def intrinsicInventory(library):
    modules = {}
    for path in sorted(library.rglob("*.moi")):
        names = directIntrinsics(path.read_text(encoding="utf-8"))
        if names:
            modules[path.relative_to(library).as_posix()] = sorted(names)
    return dict(sorted(modules.items()))
