#!/usr/bin/env python3
"""Check a staged or installed Moil without exposing checkout library paths."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
from stage_cli import inventory, LIBRARY
from library_intrinsics import intrinsicInventory


CONSUMER = r'''package example
import moilang.library.core.Option
import moilang.library.core.Some
import moilang.library.collections.map.HashMap
import moilang.library.serialization.json.Json

func main(): int {
    let answer: Option<int> = Some(42)
    let values = HashMap<int, int>((key: int) -> key)
    values.put(1, answer.valueOr(0))
    if !Json.parse("{\"answer\":42}").isSuccess() { return 1 }
    return values.get(1, 0)
}
'''


def verify(directory, version, platform):
    suffix = ".exe" if platform.startswith("windows-") else ""
    cli = directory / ("moil" + suffix)
    payload = directory / "moil-dist" / version
    manifest = json.loads((payload / "manifest.json").read_text(encoding="utf-8"))
    core = payload / ("moil-core" + suffix)
    calls = manifest["directIntrinsics"]
    if (list(calls) != sorted(calls) or calls != intrinsicInventory(payload / "library") or
            calls.get("time/SystemClock.moi") != ["wallClock"] or
            "Runtime.readBytes" not in calls.get("io/FileSystem.moi", []) or
            "registryIO" not in calls.get("runtime/process/CheckedProcess.moi", []) or
            "wallClock" in calls.get("time/LocalDate.moi", [])):
        raise ValueError("direct intrinsic inventory mismatch")
    if (manifest["schemaVersion"] != 1 or manifest["compilerVersion"] != version or
            manifest["host"] != platform or manifest["rootPackage"] != "moilang.library" or
            manifest["compilerSha256"] != hashlib.sha256(core.read_bytes()).hexdigest() or
            manifest["sources"] != inventory(payload / "library") or
            manifest["sources"] != inventory(LIBRARY)):
        raise ValueError("compiler or library inventory mismatch")
    with tempfile.TemporaryDirectory(prefix="moil consumer ") as work:
        env = {key: value for key, value in os.environ.items()
               if not key.startswith(("MOIL_", "MOIS_"))}
        scratch = work
        if suffix and os.name == "posix":
            scratch = subprocess.check_output(["cygpath", "-m", work], text=True).strip()
        env.update(TMP=scratch, TEMP=scratch)
        def run(*args, expected=0):
            process = subprocess.run([str(cli), *args], cwd=work, env=env, capture_output=True)
            if process.returncode != expected:
                raise RuntimeError(f"{args} exited {process.returncode}: {process.stdout!r} {process.stderr!r}")
            return process.stdout.strip()

        if run("--version") != f"moil {version}".encode():
            raise ValueError("launcher selected the wrong compiler")
        (Path(work) / "Main.moi").write_text(CONSUMER, encoding="utf-8")
        run("build", "Main.moi", "-o", "sample output.mlbc")
        run("sample output.mlbc", "run", expected=42)
        env["MOIL_LIBRARY_ROOT"] = "missing-library"
        run("check", "Main.moi", expected=1)
    print(f"Installed consumer passed for {version} on {platform}, library {manifest['libraryVersion']}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("version")
    parser.add_argument("platform")
    args = parser.parse_args()
    verify(args.directory.resolve(), args.version, args.platform)
