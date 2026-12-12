#!/usr/bin/env python3
"""Compare bootstrap artifacts from two detached, clean Git clones."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import re
import subprocess
import sys
import tempfile
from pathlib import Path


artifactNames = (
    "stage1.mlbc",
    "stage2.mlbc",
    "compiler-native.s",
    "compiler-native-stage2.s",
    "compiler-native-stage3.s",
)


def digest(path: Path) -> str:
    hashValue = hashlib.sha256()
    with path.open("rb") as stream:
        while True:
            chunk = stream.read(1024 * 1024)
            if not chunk:
                break
            hashValue.update(chunk)
    return hashValue.hexdigest()


def run(command: list[str], *, cwd: Path | None = None, log: Path | None = None) -> str:
    if log is None:
        result = subprocess.run(command, cwd=cwd, text=True, capture_output=True)
        if result.returncode != 0:
            raise RuntimeError(f"command failed with status {result.returncode}: {command[0]}")
        return result.stdout.strip()
    with log.open("w", encoding="utf-8") as stream:
        result = subprocess.run(command, cwd=cwd, stdout=stream, stderr=subprocess.STDOUT)
    if result.returncode != 0:
        raise RuntimeError(f"bootstrap failed with status {result.returncode}; see {log}")
    return ""


def checkout(repoUrl: str, revision: str, clonePath: Path) -> str:
    run(["git", "clone", "--quiet", "--no-checkout", repoUrl, str(clonePath)])
    run(["git", "checkout", "--quiet", "--detach", revision], cwd=clonePath)
    resolvedRevision = run(["git", "rev-parse", "HEAD"], cwd=clonePath)
    if run(["git", "status", "--porcelain"], cwd=clonePath):
        raise RuntimeError("detached Git clone is not clean")
    return resolvedRevision


def build(clonePath: Path, predecessor: Path, checkOnly: bool, log: Path) -> dict[str, str]:
    targets = ["bootstrap-check"] if checkOnly else [
        "bootstrap-check", "bootstrap-fixed-point", "bootstrap-native-self"
    ]
    run(["make", f"MOIL={predecessor}", "BUILD_DIR=build/bootstrap-clean-git", *targets], cwd=clonePath, log=log)
    if checkOnly:
        return {}
    buildPath = clonePath / "build" / "bootstrap-clean-git"
    hashes: dict[str, str] = {}
    for name in artifactNames:
        artifact = buildPath / name
        if not artifact.is_file():
            raise RuntimeError(f"missing bootstrap artifact: {name}")
        hashes[name] = digest(artifact)
    if hashes["stage1.mlbc"] != hashes["stage2.mlbc"]:
        raise RuntimeError("SnBC fixed point differs inside a clean clone")
    if len({hashes[name] for name in artifactNames[2:]}) != 1:
        raise RuntimeError("native assembly stages differ inside a clean clone")
    return hashes


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", dest="repoUrl", required=True, help="Git URL of the compiler repository")
    parser.add_argument("--revision", required=True, help="full 40-digit Git commit ID")
    parser.add_argument("--output", type=Path, required=True, help="directory for logs and provenance")
    parser.add_argument("--check-only", dest="checkOnly", action="store_true", help="validate clone and bootstrap-check without artifact comparison")
    args = parser.parse_args()
    if re.fullmatch(r"[0-9a-fA-F]{40}", args.revision) is None:
        raise RuntimeError("--revision must be a full 40-digit Git commit ID")
    if not args.checkOnly and (platform.system() != "Darwin" or platform.machine() not in ("arm64", "aarch64")):
        raise RuntimeError("native assembly comparison currently requires macOS arm64")
    predecessorValue = os.environ.get("MOIL_PREDECESSOR")
    if not predecessorValue:
        raise RuntimeError("MOIL_PREDECESSOR must name a compiler built from an authorized Git checkout")
    predecessor = Path(predecessorValue).expanduser().resolve()
    if not predecessor.is_file():
        raise RuntimeError("MOIL_PREDECESSOR is not a file")
    outputDir = args.output.resolve()
    outputDir.mkdir(parents=True, exist_ok=True)
    revisionIds: list[str] = []
    hashesByRun: list[dict[str, str]] = []
    with tempfile.TemporaryDirectory(prefix="moil-clean-git-") as temporary:
        temporaryPath = Path(temporary)
        for index in range(2):
            clonePath = temporaryPath / f"clone-{index + 1}"
            revisionIds.append(checkout(args.repoUrl, args.revision, clonePath))
            hashesByRun.append(build(clonePath, predecessor, args.checkOnly, outputDir / f"run-{index + 1}.log"))
    if revisionIds[0] != revisionIds[1]:
        raise RuntimeError("Git clones resolved different revisions")
    if hashesByRun[0] != hashesByRun[1]:
        raise RuntimeError("clean Git clones produced different bootstrap artifacts")
    report = {
        "schemaVersion": 1,
        "claim": "clean-git-bootstrap-check" if args.checkOnly else "same-host-clean-git-artifact-reproducibility",
        "revision": revisionIds[0],
        "predecessorSha256": digest(predecessor),
        "host": {"system": platform.system(), "machine": platform.machine()},
        "gates": ["bootstrap-check"] if args.checkOnly else ["bootstrap-check", "bootstrap-fixed-point", "bootstrap-native-self"],
        "artifactSha256": hashesByRun[0],
        "clonesCompared": 2,
        "independentDdc": False,
    }
    reportPath = outputDir / "provenance.json"
    reportPath.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"clean Git clones compared: 2; revision {revisionIds[0]}")
    print(f"artifact hashes compared: {len(hashesByRun[0])}")
    print(f"provenance: {reportPath}")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, RuntimeError) as error:
        print(f"clean Git bootstrap failed: {error}", file=sys.stderr)
        raise SystemExit(1)
