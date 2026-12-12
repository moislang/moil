#!/usr/bin/env python3
"""Check recovery boundaries, UTF-8 spans, determinism and parser termination."""

import json
from pathlib import Path
import subprocess
import sys


def analyze(compiler, path, schema):
    result = subprocess.run(
        [compiler, "analyze", str(path), "--schema-version", str(schema)],
        capture_output=True, timeout=15,
    )
    assert result.returncode in (0, 1), (path, result.returncode, result.stderr)
    output = result.stdout.replace(b"\r\n", b"\n")
    document = json.loads(output)
    assert document["schemaVersion"] == schema
    assert (document["status"] == "error") == (result.returncode == 1)
    return output, document


def main():
    compiler = str(Path(sys.argv[1]).resolve())
    outputDir = Path(sys.argv[2])
    outputDir.mkdir(parents=True, exist_ok=True)
    fixtures = Path("bootstrap/fixtures")
    cases = {
        "AnalysisRecoveryBoundaries": ["missingCall", "missingMember", "missingBlock", "survives"],
        "AnalysisRecoveryDeclaration": ["unfinished", "survives"],
        "AnalysisIndependentSource": ["main"],
        "AnalysisBorrowIndependentSource": ["main"],
        "AnalysisDependentSource": ["main"],
    }
    semanticCodes = {
        "AnalysisIndependentSource": [4001, 4001, 4005],
        "AnalysisBorrowIndependentSource": [4001, 5001, 4001],
        "AnalysisDependentSource": [3001, 4001],
    }
    for name, expectedNames in cases.items():
        path = fixtures / f"{name}.moi"
        source = path.read_bytes()
        explicit, legacy = analyze(compiler, path, 1)
        default = subprocess.run([compiler, "analyze", str(path)], capture_output=True, timeout=15)
        assert default.returncode == 1
        assert default.stdout.replace(b"\r\n", b"\n") == explicit
        assert set(legacy) == {"schemaVersion", "status", "tokens", "symbols", "diagnostics"}
        assert len(legacy["diagnostics"]) == 1
        for schema in (2, 3):
            output, document = analyze(compiler, path, schema)
            assert analyze(compiler, path, schema)[0] == output, "nondeterministic recovery"
            (outputDir / f"{name}.schema{schema}.json").write_bytes(output)
            expected = fixtures / "expected" / f"{name}.schema{schema}.json"
            assert output == expected.read_bytes().replace(b"\r\n", b"\n"), expected
            names = [source[symbol["start"]:symbol["start"] + symbol["length"]].decode("utf-8")
                     for symbol in document["symbols"]]
            assert names == expectedNames, names
            if name in semanticCodes:
                assert [item["code"] for item in document["diagnostics"]] == semanticCodes[name]
            for diagnostic in document["diagnostics"]:
                assert 0 <= diagnostic["start"] <= diagnostic["end"] <= len(source)
                assert diagnostic["line"] == source[:diagnostic["start"]].count(b"\n") + 1
            if schema == 3 and name not in semanticCodes:
                assert any(node["kind"] == 37 for node in document["nodes"])
                if name == "AnalysisRecoveryBoundaries":
                    # Later valid bindings inside the first two broken functions survive.
                    for marker in (b"let kept = 40", b"let kept = 41"):
                        assert any(node["kind"] == 36 and node["start"] == source.index(marker)
                                   for node in document["nodes"])
        image = outputDir / f"{name}.mlbc"
        result = subprocess.run([compiler, str(path), str(image)], capture_output=True, timeout=15)
        assert result.returncode == 1 and not image.exists(), "build accepted incomplete source"
        if name == "AnalysisIndependentSource":
            diagnostic = result.stdout + result.stderr
            assert b"MOISL4001" in diagnostic and b"MOISL4005" not in diagnostic

    # Editing may stop on any line, including an open call or nested block.
    source = (fixtures / "AnalysisRecoveryBoundaries.moi").read_bytes()
    prefixPath = outputDir / "EditingPrefix.moi"
    ends = [index + 1 for index, byte in enumerate(source) if byte == 10]
    for end in ends:
        prefixPath.write_bytes(source[:end])
        analyze(compiler, prefixPath, 3)
    for source in (b"package probe\n}}}}\nfunc survives(): int { return 42 }\n",
                   b"package probe\nfunc f(): int { let x = ; let y = ; return 0 }\n",
                   b"package probe\nfunc f(): int { pulsar work() }\nfunc survives(): int { return 42 }\n"):
        prefixPath.write_bytes(source)
        _, document = analyze(compiler, prefixPath, 3)
        if b"pulsar" in source:
            assert all(diagnostic["code"] != 2001 for diagnostic in document["diagnostics"])
    print("analysis recovery ok: schema 2/3, UTF-8 spans, surviving declarations and bounded progress")


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "--compare":
        # Windows text-mode stdout adds CRLF; compare the serialized content exactly.
        expected = Path(sys.argv[2]).read_bytes().replace(b"\r\n", b"\n")
        actual = Path(sys.argv[3]).read_bytes().replace(b"\r\n", b"\n")
        assert actual == expected, f"snapshot differs: {sys.argv[3]}"
    else:
        main()
