#!/usr/bin/env python3
"""Validate compiler module ownership and dependency boundaries."""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "bootstrap/compiler-modules.list"
ALLOWED_IMPORTS = {
    "mois.compiler": {"mois.compiler.runtime", "mois.compiler.backend", "mois.compiler.project"},
    "mois.compiler.backend": {"mois.compiler.runtime"},
    "mois.compiler.project": {"mois.compiler.runtime"},
    "mois.compiler.runtime": set(),
}
PHASE_FILES = {
    "Lex.moi", "Parse.moi", "ParseDecl.moi", "ScopeParse.moi",
    "ScopeMatch.moi", "MatchCheck.moi",
    "BorrowCheck.moi", "Emit.moi", "EmitExpr.moi", "EmitStmt.moi",
    "CompilationPipeline.moi",
}
DATA_FILES = {"Unit.moi", "Diagnostic.moi", "CompileResult.moi", "ProjectReport.moi"}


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
    if not rows or rows[0][0] != "bootstrap/src/Unit.moi":
        fail("Unit.moi must remain the first joined source")
    if len(paths) != len(set(paths)):
        fail("manifest contains duplicate source paths")
    root_paths = [path for path, scopes in rows if "root" in scopes]
    native_paths = [path for path, scopes in rows if "native" in scopes]
    if not root_paths or not native_paths:
        fail("manifest must define both root and native source sets")
    source_paths = {
        str(path.relative_to(ROOT)) for path in (ROOT / "bootstrap/src").glob("*.moi")
    }
    if set(root_paths) != source_paths:
        missing = sorted(source_paths - set(root_paths))
        fail(f"root manifest does not cover bootstrap/src: {missing}")
    scopes_by_path = {path: scopes for path, scopes in rows}
    if set(native_paths) - set(root_paths):
        fail("native sources must be a subset of root compiler sources")
    if native_paths != [path for path in root_paths if "native" in scopes_by_path[path]]:
        fail("native scope changes the canonical module order")

    source_join = (ROOT / "bootstrap/src/SourceJoin.moi").read_text()
    if '"bootstrap/compiler-modules.list"' not in source_join:
        fail("SourceJoin must read the shared module manifest")
    makefile = (ROOT / "Makefile").read_text()
    if (
        "bootstrap/compiler-modules.list" not in makefile
        or "awk -F'|'" not in makefile
        or '$$3 == "native"' not in makefile
        or "$$source" not in makefile
    ):
        fail("native build must consume source paths from the shared manifest")

    for source in (ROOT / "bootstrap/src").glob("*.moi"):
        content = source.read_text()
        package_match = re.search(r"^package ([^\s]+)", content, re.MULTILINE)
        if package_match is None:
            continue
        package = package_match.group(1)
        imports = set(re.findall(r"^import (mois\.compiler(?:\.[\w]+)?)$", content, re.MULTILINE))
        unexpected = imports - ALLOWED_IMPORTS.get(package, set())
        if unexpected:
            fail(f"{source.name} imports across a forbidden boundary: {sorted(unexpected)}")
        if source.name in (PHASE_FILES | DATA_FILES) and "Console." in content:
            fail(f"phase module writes presentation output: {source.name}")

    print(f"compiler architecture ok: {len(root_paths)} root modules, {len(native_paths)} native modules")


if __name__ == "__main__":
    main()
