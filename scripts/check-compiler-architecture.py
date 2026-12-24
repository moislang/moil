#!/usr/bin/env python3
"""Validate compiler module ownership and dependency boundaries."""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "bootstrap/compiler-modules.list"
ALLOWED_IMPORTS = {
    "mois.compiler.core": set(),
    "mois.compiler.ir": {"mois.compiler.core"},
    "mois.compiler.frontend": {"mois.compiler.core"},
    "mois.compiler.codegen": {"mois.compiler.core", "mois.compiler.frontend", "mois.compiler.ir"},
    "mois.compiler.semantic": {"mois.compiler.core", "mois.compiler.frontend", "mois.compiler.codegen"},
    "mois.compiler.analysis": {"mois.compiler.analysis.result", "mois.compiler.core", "mois.compiler.pipeline", "mois.compiler.runtime"},
    "mois.compiler.analysis.result": {"mois.compiler.core"},
    "mois.compiler.diagnostics": {"mois.compiler.core", "mois.compiler.frontend", "mois.compiler.codegen", "mois.compiler.vm"},
    "mois.compiler.runtime": set(),
    "mois.compiler.vm": {"mois.compiler.runtime"},
    "mois.compiler.backend": set(),
    "mois.compiler.backend.native": {"mois.compiler.backend"},
    "mois.compiler.project": {"mois.compiler.backend", "mois.compiler.core", "mois.compiler.analysis", "mois.compiler.analysis.result", "mois.compiler.pipeline", "mois.compiler.vm", "mois.compiler.runtime", "mois.compiler.source"},
    "mois.compiler.source": set(),
    "mois.compiler.pipeline": {"mois.compiler.core", "mois.compiler.frontend", "mois.compiler.codegen", "mois.compiler.semantic", "mois.compiler.ir", "mois.compiler.analysis", "mois.compiler.analysis.result", "mois.compiler.diagnostics", "mois.compiler.vm", "mois.compiler.runtime"},
    "mois.compiler.app": {"mois.compiler.app", "mois.compiler.backend", "mois.compiler.backend.native", "mois.compiler.analysis", "mois.compiler.analysis.result", "mois.compiler.project", "mois.compiler.pipeline", "mois.compiler.vm", "mois.compiler.runtime", "mois.compiler.source"},
}
PHASE_FILES = {
    "Lex.moi", "Parse.moi", "ParseDecl.moi", "ScopeParse.moi",
    "ScopeMatch.moi", "MatchCheck.moi",
    "BorrowCheck.moi", "Emit.moi", "EmitExpr.moi", "EmitStmt.moi",
    "CompilationPipeline.moi",
}
DATA_FILES = {"Unit.moi", "ProjectReport.moi", "AnalysisResult.moi"}


def fail(message: str) -> None:
    print(f"compiler architecture: {message}", file=sys.stderr)
    raise SystemExit(1)


def main() -> None:
    rows: list[tuple[str, set[str]]] = []
    for line_number, raw_line in enumerate(MANIFEST.read_text().splitlines(), 1):
        if not raw_line or raw_line.startswith("#"):
            continue
        fields = raw_line.split("|")
        if len(fields) < 2 or not fields[0].startswith("bootstrap/src/"):
            fail(f"malformed manifest row {line_number}")
        scopes = set(fields[1:])
        if not scopes or scopes - {"root", "native"}:
            fail(f"invalid scope in manifest row {line_number}")
        if not (ROOT / fields[0]).is_file():
            fail(f"manifest source does not exist: {fields[0]}")
        rows.append((fields[0], scopes))

    paths = [path for path, _ in rows]
    if not rows or rows[0][0] != "bootstrap/src/core/Unit.moi":
        fail("Unit.moi must remain the first joined source")
    if len(paths) != len(set(paths)):
        fail("manifest contains duplicate source paths")
    root_paths = [path for path, scopes in rows if "root" in scopes]
    native_paths = [path for path, scopes in rows if "native" in scopes]
    if not root_paths or not native_paths:
        fail("manifest must define both root and native source sets")
    source_paths = {
        path.relative_to(ROOT).as_posix() for path in (ROOT / "bootstrap/src").rglob("*.moi")
    }
    if set(root_paths) != source_paths:
        missing = sorted(source_paths - set(root_paths))
        fail(f"root manifest does not cover bootstrap/src: {missing}")
    scopes_by_path = {path: scopes for path, scopes in rows}
    if set(native_paths) - set(root_paths):
        fail("native sources must be a subset of root compiler sources")
    if native_paths != [path for path in root_paths if "native" in scopes_by_path[path]]:
        fail("native scope changes the canonical module order")

    source_join = (ROOT / "bootstrap/src/source/SourceJoin.moi").read_text()
    project_command = (ROOT / "bootstrap/src/project/ProjectCommand.moi").read_text()
    compiler_app = (ROOT / "bootstrap/src/app/Compiler.moi").read_text()
    if '"bootstrap/compiler-modules.list"' not in project_command or "project.selfBuild()" not in compiler_app:
        fail("self-build must resolve modules through the project compiler manifest")
    if "ownSource(" in compiler_app:
        fail("self-build must not use the source join")
    if '"bootstrap/runtime-modules.list"' not in source_join:
        fail("SourceJoin must read the native runtime manifest")
    runtime_paths = (ROOT / "bootstrap/runtime-modules.list").read_text().splitlines()
    if not runtime_paths or len(runtime_paths) != len(set(runtime_paths)):
        fail("runtime manifest is empty or has duplicate paths")
    actual_runtime_paths = {
        path.relative_to(ROOT).as_posix() for path in (ROOT / "bootstrap/runtime").glob("*.moi")
    }
    if set(runtime_paths) != actual_runtime_paths:
        fail("runtime manifest must cover every native runtime source")
    makefile = (ROOT / "Makefile").read_text()
    if (
        "bootstrap/compiler-modules.list" not in makefile
        or "awk -F'|'" not in makefile
        or '$$3 == "native"' not in makefile
        or "$$source" not in makefile
    ):
        fail("native build must consume source paths from the shared manifest")

    sources = list((ROOT / "bootstrap/src").rglob("*.moi"))
    functions = {}
    for source in sources:
        content = source.read_text()
        for name in re.findall(r"^(?:(?:public|private|pulsar|async) )*func (\w+)[(<]", content, re.MULTILINE):
            functions[content.split()[1] + "." + name] = content.split()[1]
    for source in sources:
        content = source.read_text()
        package_match = re.search(r"^package ([^\s]+)", content, re.MULTILINE)
        if package_match is None:
            continue
        package = package_match.group(1)
        relative_directory = source.parent.relative_to(ROOT / "bootstrap/src")
        expected_package = "mois.compiler." + ".".join(relative_directory.parts)
        if package != expected_package:
            fail(f"{source.relative_to(ROOT)} declares {package}; expected {expected_package}")
        imports = set(re.findall(r"^import (mois\.compiler(?:\.[\w]+)*)$", content, re.MULTILINE))
        body = re.sub(r'//[^\n]*|"(?:\\.|[^"\\])*"', "", content)
        calls = set(re.findall(r"(?<![\w.])(\w+)(?:<\w+>)?\s*\(", body))
        for path, owner in functions.items():
            if owner != package and owner in imports and path.rsplit(".", 1)[1] in calls and path not in imports:
                fail(f"{source.name} needs an explicit function import for {path}")
        imports = {functions.get(path, path) for path in imports}
        unexpected = imports - ALLOWED_IMPORTS.get(package, set())
        # Without HostShim the portable image would emit native-only byte conversions.
        if package in {"mois.compiler.core", "mois.compiler.codegen", "mois.compiler.source"} or source.name == "LinuxX64.moi":
            if re.search(r"\b(?:textBytes|bytesText|readBytes)\(", content):
                if "mois.compiler.runtime" not in imports:
                    fail(f"{source.name} must import mois.compiler.runtime for portable byte I/O")
                unexpected.discard("mois.compiler.runtime")
        if unexpected:
            fail(f"{source.name} imports across a forbidden boundary: {sorted(unexpected)}")
        if source.name in (PHASE_FILES | DATA_FILES) and "Console." in content:
            fail(f"phase module writes presentation output: {source.name}")

    print(f"compiler architecture ok: {len(root_paths)} root modules, {len(native_paths)} native modules")


if __name__ == "__main__":
    main()
