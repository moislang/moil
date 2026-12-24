#!/usr/bin/env python3
"""Inventory numeric categories in Moi sources and block new occurrences.

This lexical check follows compiler naming conventions. It deliberately leaves
ordinary counts, offsets and arithmetic alone. A baseline entry records each
literal, its role and multiplicity within a routine, independently of line
numbers. Use --inventory to inspect locations or --write-baseline FILE to
produce a candidate for review. Normal checks never rewrite the baseline.
"""

import argparse
from collections import Counter, defaultdict
from pathlib import Path
from tempfile import TemporaryDirectory
import re
import sys


ROOT = Path(__file__).resolve().parents[1] / "bootstrap"
BASELINE = Path(__file__).with_name("compiler-magic-numbers.baseline")

# Raw category codes belong at the wire boundary. Exempt a specific parameter
# in a specific routine, never an entire source file or VM package.
BOUNDARIES = {
    ("src/vm/ImageCode.moi", "imageOperand", "opcode"),
    ("src/vm/ImageCode.moi", "imageRuntimeArity", "callId"),
    ("src/core/TypeContracts.moi", "variableTypeBase", "typeBase"),
    ("src/core/TypeContracts.moi", "genericInstanceBase", "typeBase"),
    ("src/core/TypeContracts.moi", "variableArrayOffset", "typeBase"),
    ("src/core/TypeContracts.moi", "arrayTypeOffset", "typeBase"),
    ("src/core/TypeContracts.moi", "callableTypeBase", "typeBase"),
}
TRIVIA = re.compile(r'//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\])*"', re.S)
ROUTINE = re.compile(r"\b(?:func|method)\s+(\w+)\s*(?:<[^(){}]*>)?\(")
NUMBER = r"(?:0[xX][a-fA-F0-9_]+|0[bB][01_]+|[0-9][0-9_]*)\b"
LITERAL = rf"(?:-\s*)?{NUMBER}"
CATEGORY = re.compile(
    r"^(?:k|nk|tk|ck|ty|op|tok|kindOf|tagOf|typeOf|callId|failureCode|reg|abi)$"
    r"|(?:kind|kinds|tag|tags|opcode|opcodes|phase|_ty|_tk|_nk|typeCode|"
    r"token|tokenId|nodeId|typeId|type|role|register|diagnosticCode|errorCode)$",
    re.I,
)
SUBJECT = r"\b([A-Za-z_]\w*)(?:\s*(?:\[(?:[^\[\];{}]|\[[^\[\]]*\])*\]|\([^;(){}\n]*\)))?"
COMPARE = re.compile(rf"{SUBJECT}(?:\s*:\s*int)?\s*(==|!=|>=|<=|>|<|=)\s*({LITERAL})")
REVERSE = re.compile(rf"(?<![\w-])({LITERAL})\s*(==|!=|>=|<=|>|<)\s*(?:\w+\.)*([A-Za-z_]\w*)")
MATCH = re.compile(rf"\bmatch\s+(?:\w+\.)*{SUBJECT}\s*\{{([^{{}}]*)\}}")
ARM = re.compile(rf"(?:^|,)\s*({LITERAL})\s*->")
CALL = re.compile(
    rf"\b(?:(stackOp|codecOp|emitJump|vmFail)\s*\(\s*\w+\s*,|"
    rf"(atTok|typeFail)\s*\(\s*\w+\s*,\s*\w+\s*,|"
    rf"(matchFail)\s*\(\s*\w+\s*,\s*\w+\s*,\s*\w+\s*,|"
    rf"(\w+)\.push\s*\()\s*({LITERAL})\s*[,)]"
)
# Legacy type IDs also appear in arithmetic on variables with arbitrary names.
TYPE_BASE = re.compile(r"\b(?:10000|[1-7]000000|2010000|3010000)\b")


def inspect(path, text):
    """Yield (routine, subject, role, literal, line) in source order."""
    code = TRIVIA.sub(lambda m: re.sub(r"[^\n]", " ", m.group()), text)
    hits = []
    for m in COMPARE.finditer(code):
        subject, op, value = m.groups()
        if CATEGORY.search(subject):
            hits.append((m.start(3), subject, op, value))
    for m in REVERSE.finditer(code):
        value, op, subject = m.groups()
        if CATEGORY.search(subject):
            hits.append((m.start(1), subject, "left" + op, value))
    for m in MATCH.finditer(code):
        if CATEGORY.search(m[1]):
            for arm in ARM.finditer(m[2]):
                hits.append((m.start(2) + arm.start(1), m[1], "case", arm[1]))
    for m in CALL.finditer(code):
        if m[1] or m[2] or m[3] or CATEGORY.search(m[4]):
            hits.append((m.start(5), m[1] or m[2] or m[3] or m[4], "arg", m[5]))
    classified = {offset for offset, *_ in hits}
    for m in TYPE_BASE.finditer(code):
        if m.start() not in classified:
            hits.append((m.start(), "typeBase", "literal", m[0]))

    routines = iter(ROUTINE.finditer(code))
    upcoming = next(routines, None)
    current = "<module>"
    line = 1
    previous = 0
    for offset, subject, role, value in sorted(hits):
        while upcoming and upcoming.start() < offset:
            current = upcoming[1]
            upcoming = next(routines, None)
        if (path, current, subject) in BOUNDARIES:
            continue
        line += code.count("\n", previous, offset)
        previous = offset
        yield current, subject, role, "".join(value.split()), line


def numeric_kind_comparison(subject, role):
    return subject == "kind" and role.removeprefix("left") in {"==", "!=", "<", ">", "<=", ">="}


def inventory(root):
    entries = defaultdict(list)
    for tree in ("src", "runtime", "library"):
        if tree == "library" and not (root / tree).exists():
            continue
        files = sorted((root / tree).rglob("*.moi"))
        if not files:
            raise ValueError(f"no Moi sources under {root / tree}")
        for source in files:
            path = source.relative_to(root).as_posix()
            for routine, subject, role, value, line in inspect(path, source.read_text(encoding="utf-8")):
                if tree == "library" and not numeric_kind_comparison(subject, role):
                    continue
                entries[path, routine, subject, role, value].append(line)
    return entries


def write_baseline(path, entries):
    groups = defaultdict(list)
    for key, lines in sorted(entries.items()):
        groups[key[:-1]].extend([key[-1]] * len(lines))
    rows = ["# path routine subject role literals (one entry per occurrence)"]
    for key, values in groups.items():
        rows.append(" ".join([*key, *values]))
    path.write_text("\n".join(rows) + "\n", encoding="utf-8")


def allowances(path):
    result = Counter()
    for row in path.read_text(encoding="utf-8").splitlines():
        if row and not row.startswith("#"):
            source, routine, subject, role, values = row.split(maxsplit=4)
            result.update((source, routine, subject, role, value) for value in values.split())
    return result


def self_test():
    with TemporaryDirectory() as directory:
        root = Path(directory)
        source = root / "src/vm/ImageCode.moi"
        source.parent.mkdir(parents=True)
        (root / "runtime").mkdir()
        (root / "runtime/Foo.moi").write_text("func foo() { return 1 }")
        original = """func imageOperand(opcode: int) { if opcode == 7 { return 0 } }
func example() {
    // if kind == 98 {}
    let text = "phase = 12"
    if bg.nk[ids[i]] == 7 || -4 != node.ty { return }
    stackOp(code, 30)
    let tag: int = 6
    let value = match op { 8 -> 3, _ -> 0 }
    let index = id - 7000000
}"""
        source.write_text(original)
        entries = inventory(root)
        if sorted(k[-1] for k in entries) != ["-4", "30", "6", "7", "7000000", "8"]:
            raise AssertionError(f"unexpected category inventory: {entries}")
        path = root / "baseline"
        write_baseline(path, entries)
        allowed = allowances(path)
        for change, expected in [("", 0), ("stackOp(code, 31)", 1),
                                 ("stackOp(code, 30)\n    stackOp(code, 30)", 1)]:
            source.write_text("\n" + original.replace("stackOp(code, 30)", change))
            current = Counter({k: len(v) for k, v in inventory(root).items()})
            if sum((current - allowed).values()) != expected:
                raise AssertionError(f"incorrect baseline comparison: {change}")
        (root / "library").mkdir()
        (root / "library/Example.moi").write_text(
            "func example() { if kind == 10 || 61 != item.kind { return } }"
        )
        hits = [k[-1] for k in inventory(root) if k[0].startswith("library/")]
        if sorted(hits) != ["10", "61"]:
            raise AssertionError(f"missed numeric kind comparison: {hits}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    parser.add_argument("--baseline", type=Path, default=BASELINE)
    parser.add_argument("--inventory", action="store_true", help="also print every existing location")
    parser.add_argument("--self-test", action="store_true", help="exercise the guard before checking sources")
    parser.add_argument("--write-baseline", type=Path, metavar="FILE")
    args = parser.parse_args()
    if args.self_test:
        self_test()
    entries = inventory(args.root)
    if args.write_baseline:
        write_baseline(args.write_baseline, entries)
        return 0
    allowed = allowances(args.baseline)
    totals = Counter()
    added = 0
    for key, lines in sorted(entries.items()):
        path, routine, subject, role, value = key
        totals[path.rsplit("/", 1)[0]] += len(lines)
        for i, line in enumerate(lines):
            detail = f"{path}:{line}: {routine} {subject} {role} {value}"
            if numeric_kind_comparison(subject, role) or i >= allowed[key]:
                print(f"new numeric category: {detail}", file=sys.stderr)
                added += 1
            elif args.inventory:
                print(detail)
    for folder, count in sorted(totals.items()):
        print(f"  {folder}: {count}")
    print(f"compiler numeric categories: {sum(totals.values())} occurrences, {added} new")
    return int(added != 0)


if __name__ == "__main__":
    sys.exit(main())
