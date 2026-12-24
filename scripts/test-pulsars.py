"""Regression tests for project compilation, task scheduling and diagnostics."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
fixtures = root / "bootstrap/fixtures/projects"
compiler = Path(shutil.which(sys.argv[1]) or sys.argv[1]).resolve()
library = root / "bootstrap/library"


def check(*args, status=42, expected=()):
    result = subprocess.run([compiler, *args], capture_output=True, text=True,
                            cwd=root, timeout=45, env=env)
    output = result.stdout + result.stderr
    if result.returncode != status or any(word not in output for word in expected):
        raise AssertionError((args, result.returncode, output))


with tempfile.TemporaryDirectory() as path:
    work = Path(path)
    env = dict(os.environ, TEMP=path, TMP=path, MOIL_LIBRARY_ROOT=str(library),
               MOIL_MEMORY_ROOT=str(library / "memory"))
    for project in ("pulsarJoin", "pulsarChannel", "pulsarMpmc", "pulsarGroup", "pulsarSync"):
        check("run", fixtures / project / "Main.moi")
    check("run", fixtures / "httpSockets/Main.moi", status=38)
    (work / "moislang.properties").write_text(
        "project.name = test\nproject.version = 0.1.0\nroot.package = example\n"
        f"source.dir = .\nlibrary.paths = {library.as_posix()}\n")
    file = work / "Main.moi"
    package = "package example\n"
    tasks = "import moilang.library.concurrency.pulsar.Pulsar\n"
    file.write_text(package + tasks + """
pulsar func increment(values: int[]): int { values[0] = values[0] + 1; return values[0] }
pulsar func echo<T>(value: T): T { return value }
pulsar func noop(): void {}
func main(): int {
    var list: int[] = [41]
    let job = increment(list)
    let value = echo("test")
    let empty = noop()
    echo(1)
    if value.join().valueOr("") != "test" || empty.join().isSuccess() == false { return 0 }
    let result = job.join().valueOr(0)
    if list[0] != 41 { return 0 }
    return result
}
""")
    check("run", file, expected=("MOISW0003", "MOISW0004"))
    write = """import moilang.library.io.FileSystem
pulsar func save(path: string): void {
    let files = FileSystem()
    files.writeText(path, "test")
}
"""
    build = ("build", file, "-o", work / "test.mlbc")
    for second, status, code in [("a", 1, "MOISL5006"), ("b", 0, "MOISW0002")]:
        file.write_text(package + tasks + write +
                        'func main(): int { save("a"); save("' + second + '"); return 0 }\n')
        check(*build, status=status, expected=(code,))
    file.write_text(package + "import moilang.library.concurrency.sync.Semaphore\n"
                    "func main(): int { let gate = Semaphore(0); return 1 }\n")
    check(*build, status=1, expected=("MOISL5008",))
    file.write_text(package + "func main(): int { return vmSocket(1) }\n")
    check(*build, status=1, expected=("MOISL4043",))
    file.write_text(package + tasks + """import moilang.library.net.http.HttpSockets
pulsar func bad(socket: HttpSockets): void { socket.close() }
func main(): int { let client = HttpSockets(); bad(client); return 0 }
""")
    check(*build, status=1, expected=("MOISL5003",))
print("Pulsar regression checks passed")
