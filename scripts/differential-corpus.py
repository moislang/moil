#!/usr/bin/env python3
"""Run a versioned compiler differential and reproducible local timing sample."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import re
import statistics
import subprocess
import sys
import tempfile
import time
from pathlib import Path


errorCodePattern = re.compile(rb"error\[(MOISL[0-9]+)\]")


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def fileDigest(path: Path) -> str:
    return digest(path.read_bytes())


def gitOutput(repo: Path, *args: str) -> str:
    result = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, check=True)
    return result.stdout.strip()


def provenance(repo: Path, binary: Path, requireClean: bool) -> dict[str, object]:
    root = Path(gitOutput(repo, "rev-parse", "--show-toplevel")).resolve()
    binary = binary.resolve(strict=True)
    if not binary.is_relative_to(root):
        raise ValueError("compiler binary must belong to its declared Git checkout")
    if not os.access(binary, os.X_OK):
        raise ValueError("compiler binary is not executable")
    dirty = bool(gitOutput(root, "status", "--porcelain"))
    if dirty and requireClean:
        raise ValueError("Git checkout is dirty; omit --require-clean for a development run")
    return {
        "revision": gitOutput(root, "rev-parse", "HEAD"),
        "dirty": dirty,
        "binarySha256": fileDigest(binary),
    }


def execute(command: list[str]) -> dict[str, object]:
    started = time.perf_counter_ns()
    with tempfile.TemporaryFile() as stdoutFile, tempfile.TemporaryFile() as stderrFile:
        process = subprocess.Popen(command, stdout=stdoutFile, stderr=stderrFile)
        if hasattr(os, "wait4"):
            _, waitStatus, usage = os.wait4(process.pid, 0)
            process.returncode = os.waitstatus_to_exitcode(waitStatus)
            peakRssBytes = usage.ru_maxrss * (1024 if sys.platform.startswith("linux") else 1)
        else:
            process.wait()
            peakRssBytes = None
        duration = time.perf_counter_ns() - started
        stdoutFile.seek(0)
        stderrFile.seek(0)
        stdout = stdoutFile.read()
        stderr = stderrFile.read()
    return {
        "status": process.returncode,
        "stdout": stdout,
        "stderr": stderr,
        "durationNs": duration,
        "peakRssBytes": peakRssBytes,
    }


def summary(samples: list[int]) -> dict[str, object]:
    return {
        "samplesNs": samples,
        "minNs": min(samples),
        "medianNs": int(statistics.median(samples)),
        "maxNs": max(samples),
    }


def memorySummary(samples: list[int]) -> dict[str, object]:
    return {
        "samplesBytes": samples,
        "minBytes": min(samples),
        "medianBytes": int(statistics.median(samples)),
        "maxBytes": max(samples),
    }


def code(result: dict[str, object]) -> str | None:
    output = result["stdout"] + result["stderr"]
    match = errorCodePattern.search(output)
    return match.group(1).decode("ascii") if match else None


def checkResult(case: dict[str, object], role: str, result: dict[str, object], artifact: Path) -> None:
    mode = case["mode"]
    if mode != "reject":
        if result["status"] != 0 or not artifact.is_file():
            raise RuntimeError(f"{case['name']}: {role} failed to compile: {result['stdout']!r} {result['stderr']!r}")
    else:
        expected = case["referenceCode" if role == "reference" else "candidateCode"]
        if result["status"] == 0 or artifact.exists() or code(result) != expected:
            raise RuntimeError(f"{case['name']}: {role} rejection differs: {result['stdout']!r} {result['stderr']!r}")


def runCase(
    case: dict[str, object], candidate: Path, reference: Path, root: Path, work: Path, warmups: int, samples: int
) -> dict[str, object]:
    source = (root / case["source"]).resolve(strict=True)
    if not source.is_relative_to(root):
        raise ValueError(f"source escapes candidate checkout: {case['source']}")
    sourceHash = fileDigest(source)
    compileTimes: dict[str, list[int]] = {"reference": [], "candidate": []}
    compileMemory: dict[str, list[int]] = {"reference": [], "candidate": []}
    artifacts: dict[str, Path] = {}
    artifactHashes: dict[str, list[str]] = {"reference": [], "candidate": []}
    rejectionCodes: dict[str, str | None] = {}
    for iteration in range(warmups + samples):
        for role, compiler in (("reference", reference), ("candidate", candidate)):
            extension = "bundle" if role == "reference" else "mlbc"
            artifact = work / f"{case['name']}-{role}-{iteration}.{extension}"
            command = (
                [str(compiler), "build", str(source), "-o", str(artifact)]
                if role == "reference"
                else [str(compiler), str(source), str(artifact)]
            )
            result = execute(command)
            checkResult(case, role, result, artifact)
            if iteration >= warmups:
                compileTimes[role].append(result["durationNs"])
                if result["peakRssBytes"] is not None:
                    compileMemory[role].append(result["peakRssBytes"])
                if artifact.exists():
                    artifactHashes[role].append(fileDigest(artifact))
                else:
                    rejectionCodes[role] = code(result)
            if iteration == warmups and artifact.exists():
                artifacts[role] = artifact
    if case["mode"] != "reject" and len(set(artifactHashes["candidate"])) != 1:
        raise RuntimeError(f"{case['name']}: candidate images differ between compilation samples")

    report: dict[str, object] = {
        "name": case["name"],
        "category": case["category"],
        "mode": case["mode"],
        "source": case["source"],
        "sourceSha256": sourceHash,
        "compile": {role: summary(values) for role, values in compileTimes.items()},
        "compilePeakRssBytes": {
            role: memorySummary(values) if values else None for role, values in compileMemory.items()
        },
        "artifact": {
            role: {"bytes": path.stat().st_size, "sha256": fileDigest(path)}
            for role, path in artifacts.items()
        },
        "diagnosticCodes": rejectionCodes,
    }
    if case["mode"] == "reject":
        if fileDigest(source) != sourceHash:
            raise RuntimeError(f"{case['name']}: source changed during the differential")
        return report

    runtimeTimes: dict[str, list[int]] = {"reference": [], "candidate": []}
    runtimeMemory: dict[str, list[int]] = {"reference": [], "candidate": []}
    observed: dict[str, dict[str, object]] = {}
    for iteration in range(warmups + samples):
        for role, command in (
            ("reference", [str(artifacts["reference"])]),
            ("candidate", [str(candidate), str(artifacts["candidate"]), "run"]),
        ):
            result = execute(command)
            output = {"status": result["status"], "stdout": result["stdout"], "stderr": result["stderr"]}
            if role in observed and output != observed[role]:
                raise RuntimeError(f"{case['name']}: {role} runtime result changed between samples")
            observed[role] = output
            if iteration >= warmups:
                runtimeTimes[role].append(result["durationNs"])
                if result["peakRssBytes"] is not None:
                    runtimeMemory[role].append(result["peakRssBytes"])
    if case["mode"] == "run":
        if observed["candidate"] != observed["reference"]:
            raise RuntimeError(f"{case['name']}: candidate runtime differs from reference")
        if observed["reference"]["status"] != case["exit"] or observed["reference"]["stdout"] != case["stdout"].encode():
            raise RuntimeError(f"{case['name']}: runtime result differs from the versioned expectation")
        report["result"] = {"exit": observed["candidate"]["status"], "stdout": case["stdout"]}
    else:
        for role in ("reference", "candidate"):
            if observed[role]["status"] != case[f"{role}Exit"] or observed[role]["stdout"] != case[f"{role}Stdout"].encode():
                raise RuntimeError(f"{case['name']}: {role} changed from its documented divergence")
        if observed["candidate"] == observed["reference"]:
            raise RuntimeError(f"{case['name']}: documented divergence has converged; update the manifest")
        report["result"] = {
            role: {"exit": observed[role]["status"], "stdout": case[f"{role}Stdout"]}
            for role in ("reference", "candidate")
        }
    report["runtime"] = {role: summary(values) for role, values in runtimeTimes.items()}
    report["runtimePeakRssBytes"] = {
        role: memorySummary(values) if values else None for role, values in runtimeMemory.items()
    }
    if fileDigest(source) != sourceHash:
        raise RuntimeError(f"{case['name']}: source changed during the differential")
    return report


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--candidate-repo", dest="candidateRepo", type=Path, required=True)
    parser.add_argument("--candidate", type=Path, required=True)
    parser.add_argument("--reference-repo", dest="referenceRepo", type=Path, required=True)
    parser.add_argument("--reference", type=Path, required=True)
    parser.add_argument("--manifest", type=Path, default=Path("bootstrap/corpus/manifest.json"))
    parser.add_argument("--output-dir", dest="outputDir", type=Path, required=True)
    parser.add_argument("--warmups", type=int, default=1)
    parser.add_argument("--samples", type=int, default=3)
    parser.add_argument("--require-clean", dest="requireClean", action="store_true")
    args = parser.parse_args()
    if args.samples < 1 or args.warmups < 0:
        parser.error("samples must be positive and warmups nonnegative")
    root = Path(gitOutput(args.candidateRepo, "rev-parse", "--show-toplevel")).resolve()
    manifest = args.manifest.resolve(strict=True)
    data = json.loads(manifest.read_text())
    if data.get("version") != 1 or not isinstance(data.get("cases"), list):
        parser.error("unsupported corpus manifest")
    manifestHash = fileDigest(manifest)
    candidateProvenance = provenance(args.candidateRepo, args.candidate, args.requireClean)
    referenceProvenance = provenance(args.referenceRepo, args.reference, args.requireClean)
    args.outputDir.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="differential-", dir=args.outputDir) as temporary:
        reports = [
            runCase(case, args.candidate.resolve(), args.reference.resolve(), root, Path(temporary), args.warmups, args.samples)
            for case in data["cases"]
        ]
    if fileDigest(manifest) != manifestHash:
        raise RuntimeError("corpus manifest changed during the differential")
    for role, repo, binary, original in (
        ("candidate", args.candidateRepo, args.candidate, candidateProvenance),
        ("reference", args.referenceRepo, args.reference, referenceProvenance),
    ):
        current = provenance(repo, binary, args.requireClean)
        if current["revision"] != original["revision"] or current["binarySha256"] != original["binarySha256"]:
            raise RuntimeError(f"{role} compiler or Git revision changed during the differential")
    report = {
        "schemaVersion": 2,
        "host": {
            "system": platform.system(),
            "release": platform.release(),
            "machine": platform.machine(),
            "python": platform.python_version(),
            "logicalCpuCount": os.cpu_count(),
            "peakRssMethod": "wait4.ru_maxrss" if hasattr(os, "wait4") else None,
        },
        "targets": {"reference": "native-bundle", "candidate": "snbc-executor"},
        "manifestSha256": manifestHash,
        "warmups": args.warmups,
        "samples": args.samples,
        "candidate": candidateProvenance,
        "reference": referenceProvenance,
        "cases": reports,
    }
    (args.outputDir / "report.json").write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
    for case in reports:
        if case["mode"] == "known-divergence":
            print(f"{case['name']}: known divergence verified")
        else:
            print(f"{case['name']}: {case['mode']} differential passed")
    print(f"report: {args.outputDir / 'report.json'}")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f"differential corpus failed: {error}", file=sys.stderr)
        raise SystemExit(1)
