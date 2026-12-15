"""Run external consumers with a self-hosted Mois CLI and its optional native driver."""
import argparse
import os
from pathlib import Path
import subprocess
import shutil
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parents[1]
projects = root / "bootstrap/fixtures/projects"
cases = ("genericCollections", "decimalContracts", "portableLibrary", "jsonReader", "applications", "resultMatch", "telemetry")
parser = argparse.ArgumentParser()
parser.add_argument("compiler")
parser.add_argument("--native", action="store_true")
parser.add_argument("--library", type=Path, default=root / "bootstrap/library")
parser.add_argument("--case", choices=cases, action="append")
args = parser.parse_args()


def execute(command, expected, native=False):
    env = os.environ.copy()
    if native:
        env["MOIS_MEMORY_REPORT"] = "1"
    result = subprocess.run(command, capture_output=True, text=True, timeout=90, env=env)
    if result.returncode != expected or (native and "live blocks 0, live bytes 0" not in result.stderr):
        raise SystemExit(f"{command} exited {result.returncode}, expected {expected}\n"
                         f"{result.stdout}\n{result.stderr}")
    return result.stdout


with TemporaryDirectory() as work:
    # Compile outside the checkout so the selected distribution supplies all imports.
    library = args.library.resolve()
    if not (library / "moislang.properties").is_file():
        raise SystemExit(f"missing library manifest in {library}")
    for name in args.case or cases:
        project = Path(work) / "projects" / name
        project.mkdir(parents=True)
        source = project / "Main.moi"
        shutil.copyfile(projects / name / "Main.moi", source)
        manifest = (projects / name / "moislang.properties").read_text()
        (project / "moislang.properties").write_text(manifest.replace("../../../library", str(library)))
        output = execute([args.compiler, "run", source], 42)
        if args.native:
            binary = Path(work) / name
            execute([args.compiler, "build", source, "--native", "-o", binary], 0)
            if execute([binary], 42, native=True) != output:
                raise SystemExit(f"{name}: native output differs from VM")
        print(name, "VM + native" if args.native else "VM", "ok")

    if not args.case:
        for domain, contract, arguments, mutation in [
            ("map", "Map", "int, int", "put(1, 2)"),
            ("list", "List", "int", "add(1)"),
        ]:
            source = Path(work) / "projects/genericCollections/Main.moi"
            source.write_text(f"""package example
import moilang.library.collections.{domain}.{contract}
func write(source: {contract}<{arguments}>): unit {{ source.{mutation} }}
func main(): int {{ return 0 }}
""")
            result = subprocess.run([args.compiler, "run", source], text=True,
                                    capture_output=True, timeout=30)
            diagnostic = result.stdout + result.stderr
            if result.returncode != 1 or "MOISL3001" not in diagnostic or "Main.moi:3:" not in diagnostic:
                raise SystemExit(f"expected rejection of {contract} mutation on line 3\n{diagnostic}")
            print(contract, "read-only mutation rejected")
