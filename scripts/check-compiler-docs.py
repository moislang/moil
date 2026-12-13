#!/usr/bin/env python3
"""Check architecture docs against the compiler source tree."""

from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
OVERVIEW = ROOT / "docs/architecture/overview.md"
ANALYSIS = ROOT / "docs/architecture/compiler-analysis-api.md"
DIAGNOSTICS = ROOT / "docs/roadmap/diagnostics.md"


def fail(message: str) -> None:
    print(f"compiler docs: {message}", file=sys.stderr)
    raise SystemExit(1)


def ownership_rows(text: str) -> list[tuple[str, str]]:
    lines = text.splitlines()
    start = next((index for index, line in enumerate(lines) if line.strip() == "## Current source ownership"), None)
    if start is None:
        fail("overview.md is missing '## Current source ownership'")
    rows: list[tuple[str, str]] = []
    header_seen = False
    for line in lines[start + 1 :]:
        if line.startswith("## "):
            break
        if not line.startswith("|"):
            continue
        cells = [cell.strip().strip("`") for cell in line.strip().strip("|").split("|")]
        if len(cells) < 2:
            fail(f"ownership row has too few columns: {line}")
        if not header_seen:
            if cells[0] != "Directory" or cells[1] != "Package":
                fail(f"ownership table must start with Directory and Package, found {cells[:2]}")
            header_seen = True
            continue
        if cells[0].replace("-", "").replace(":", "") == "":
            continue
        rows.append((cells[0], cells[1]))
    if not rows:
        fail("ownership table has no directories")
    return rows


def main() -> None:
    overview = OVERVIEW.read_text(encoding="utf-8")
    analysis = ANALYSIS.read_text(encoding="utf-8")
    diagnostics = DIAGNOSTICS.read_text(encoding="utf-8")
    if "frontend writes SnBC" in overview or "next architecture gate" in overview:
        fail("overview.md still describes a stale pipeline or self-build gate")
    if "compileScopedSource" not in overview or "buildTypedIr" not in overview:
        fail("overview.md must name compileScopedSource and buildTypedIr")
    if "future borrow checker" in diagnostics:
        fail("diagnostics.md still calls the borrow checker future")
    architecture = (ROOT / ".claude/rules/architecture.md").read_text(encoding="utf-8")
    if "The C toolchain (`moislang/moisc` and the installed `moil`) is read-only." not in architecture:
        fail("architecture.md must keep the C toolchain read-only")
    if "Phases 16, 17, and 18" not in analysis:
        fail("analysis API doc must state which phases JSON reports as 3001")
    if "does not yet expose the internal error nodes" in analysis:
        fail("analysis API doc still denies recovery nodes")

    rows = ownership_rows(overview)
    documented = {directory: package for directory, package in rows}
    if len(documented) != len(rows):
        fail("ownership table repeats a directory")
    actual = {
        path.parent.relative_to(ROOT).as_posix()
        for path in (ROOT / "bootstrap/src").rglob("*.moi")
    }
    missing = sorted(actual - set(documented))
    extra = sorted(set(documented) - actual)
    if missing:
        fail(f"ownership table omits directories: {missing}")
    if extra:
        fail(f"ownership table names missing directories: {extra}")
    for directory, package in documented.items():
        relative = directory.removeprefix("bootstrap/src/")
        expected = "mois.compiler." + relative.replace("/", ".")
        if package != expected:
            fail(f"{directory} documents {package}; expected {expected}")
    print(f"compiler docs ok: {len(actual)} source directories")


if __name__ == "__main__":
    main()
