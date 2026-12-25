#!/usr/bin/env python3
"""Stage the same versioned compiler and library for archives and MSI."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
from library_intrinsics import intrinsicInventory

ROOT = Path(__file__).resolve().parents[1]
LIBRARY = ROOT / "bootstrap/library"


def inventory(library):
    sources = sorted(library.rglob("*.moi"))
    if not sources:
        raise ValueError("standard library is empty")
    return {path.relative_to(library).as_posix(): hashlib.sha256(path.read_bytes()).hexdigest()
            for path in [library / "moislang.properties", *sources]}


def windowsLauncher(destination, version):
    windows = os.environ.get("SystemRoot") or os.environ["SYSTEMROOT"]
    if os.name == "posix":  # MSYS2
        windows = subprocess.check_output(["cygpath", "-u", windows], text=True).strip()
    csc = Path(windows) / "Microsoft.NET/Framework/v4.0.30319/csc.exe"
    template = (ROOT / "packaging/windows/Launcher.cs").read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as directory:
        work = Path(directory)
        (work / "Launcher.cs").write_text(template.replace("@VERSION@", version), encoding="utf-8")
        subprocess.run([str(csc), "-nologo", "-platform:anycpu", "-optimize+", "-out:moil.exe",
                        "Launcher.cs"], cwd=work, check=True)
        shutil.copyfile(work / "moil.exe", destination / "moil.exe")
    shutil.copyfile(ROOT / "scripts/moil.ps1", destination / "moil.ps1")


def stage(compiler, destination, version, platform):
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?", version):
        raise ValueError("invalid CLI version")
    windows = platform.startswith("windows-")
    payload = destination / "moil-dist" / version
    library = payload / "library"
    library.mkdir(parents=True)
    properties = {}
    for line in (LIBRARY / "moislang.properties").read_text(encoding="utf-8").splitlines():
        key, separator, value = line.partition("=")
        if separator:
            properties[key.strip()] = value.strip()
    sources = inventory(LIBRARY)
    for name in sources:
        target = library / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(LIBRARY / name, target)
    core = payload / ("moil-core.exe" if windows else "moil-core")
    shutil.copyfile(compiler, core)
    manifest = {
        "schemaVersion": 1,
        "compilerVersion": version,
        "compilerSha256": hashlib.sha256(core.read_bytes()).hexdigest(),
        "host": platform,
        "libraryVersion": properties["project.version"],
        "rootPackage": properties["root.package"],
        "directIntrinsics": intrinsicInventory(library),
        "sources": sources,
    }
    (payload / "manifest.json").write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if windows:
        windowsLauncher(destination, version)
    else:
        core.chmod(0o755)
        launcher = destination / "moil"
        template = (ROOT / "packaging/moil.sh").read_text(encoding="utf-8")
        launcher.write_bytes(template.replace("@VERSION@", version).encode())
        launcher.chmod(0o755)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("compiler", type=Path)
    parser.add_argument("destination", type=Path)
    parser.add_argument("version")
    parser.add_argument("platform")
    args = parser.parse_args()
    stage(args.compiler, args.destination, args.version, args.platform)
