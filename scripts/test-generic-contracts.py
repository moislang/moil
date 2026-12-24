"""Verify explicit generic contracts in the compiler and schema 4 diagnostics."""

import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory


def check(compiler, path, status):
    run = subprocess.run([compiler, "run", str(path)], capture_output=True, timeout=60)
    assert run.returncode == status, (path, run.returncode, run.stdout, run.stderr)
    analysis = subprocess.run([compiler, "analyze", str(path), "--schema-version", "4"],
                              capture_output=True, timeout=60)
    assert analysis.returncode == int(status != 42), (path, analysis.stderr)
    diagnostics = json.loads(analysis.stdout)["diagnostics"]
    if status == 42:
        assert diagnostics == [], diagnostics
        return
    source = path.read_bytes()
    start = source.rindex(b"Source")
    end = start + len(b"Source")
    assert b"MOISL4012" in run.stdout + run.stderr, (path, run.stdout, run.stderr)
    assert f"span {start}..{end}".encode() in run.stdout + run.stderr, path
    assert [(d["code"], d["start"], d["end"]) for d in diagnostics] == [(4012, start, end)], diagnostics


compiler = str(Path(sys.argv[1]).resolve())
check(compiler, Path("bootstrap/fixtures/ExplicitContracts.moi"), 42)
with TemporaryDirectory() as folder:
    for name, contract, declaration in [
        ("RawInterface", "interface", "class Box<T> : Source {}"),
        ("RawTrait", "trait", "class Box<T> : Source {}"),
        ("RawImpl", "trait", "class Box<T> {}\nimpl Source for Box<T> {}"),
        ("RawSecond", "interface", "interface Other {}\nclass Box<T> : Other, Source {}"),
        ("RawConcrete", "interface", "class Item : Source {}"),
    ]:
        file = Path(folder) / (name + ".moi")
        code = f"package example\n{contract} Source<T> {{}}\n{declaration}\nfunc main(): int {{ return 42 }}\n"
        file.write_bytes(code.encode())
        check(compiler, file, 1)
    mismatch = Path(folder) / "WrongMapping.moi"
    mismatch.write_bytes(b"""package example
interface Source<T> { method read(): T; }
class Pair<A, B> : Source<A> {
    private var second: B
    public method read(): B { return second }
}
func main(): int { return 42 }
""")
    check(compiler, mismatch, 1)
print("explicit generic contracts ok")
