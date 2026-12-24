"""Run external consumers with a self-hosted Mois CLI and its optional native driver."""
import argparse
import os
from pathlib import Path
import subprocess
import shutil
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parents[1]
projects = root / "bootstrap/fixtures/projects"
cases = ("genericCollections", "typedCollections", "decimalContracts", "portableLibrary", "jsonReader", "codec", "applications", "resultMatch", "telemetry")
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

    if not args.case or "resultMatch" in args.case:
        source = Path(work) / "projects/resultMatch/Main.moi"
        imports = source.read_text().split("func load(")[0]
        line = imports.count("\n") + 1
        for code, declaration in [
            (4007, "func f(): Result<void, HexError> { return Failure<void, HexError>(null) }"),
            (4007, "func f(): Result<void, HexError> { return Success<void, void>(42) }"),
            (4011, "func f(): Result<int, HexError> { return Success<void, void>() }"),
            (4016, "func f(): Result<int, HexError> { return Failure(1) }"),
            (4016, "func f(): Result<void, HexError> { return Failure<void, void>() }"),
            (4011, 'func f(): Result<int, void> { return Failure<void, HexError>(HexError(1,0,"")) }'),
            (4016, "func f(): Result<int, HexError> { return Failure<void, int>(1) }"),
            (4016, "func f(): Result<int, HexError> { return Success<int, HexError>(1) }"),
            (4016, 'func f(): Result<int, HexError> { return Failure<int, HexError>(HexError(1,0,"")) }'),
            (4011, 'func f(): Result<int, HexError> { return Failure<void, Error>(HexError(1,0,"")) }'),
            (4011, "func f(): void { return 7 }"),
            (4027, "func f(): unit { return }"),
            (4011, "func f(): void { return null }"),
            (4040, "func f(status: Result<void, Error>): Result<int, HexError> { status! return Success<int, void>(1) }"),
            (4011, "func f(): Result<int, HexError> { return null }"),
            (4007, "func f(): Result<void, HexError> { return Failure<void, HexError>(1) }"),
            (4006, "func f(): Result<int, HexError> { return Success<int, void>() }"),
            (4006, "func f(): Result<void, HexError> { return Failure<void, HexError>() }"),
        ]:
            source.write_text(imports + declaration + "\nfunc main(): int { return 0 }\n", encoding="utf-8")
            result = subprocess.run([args.compiler, "run", source], text=True,
                                    capture_output=True, timeout=30)
            diagnostic = result.stdout + result.stderr
            if result.returncode != 1 or f"MOISL{code}" not in diagnostic or f"Main.moi:{line}:" not in diagnostic:
                raise SystemExit(f"expected MOISL{code} in {declaration}\n{diagnostic}")
        print("void and typed failure checks ok")

    if not args.case or "typedCollections" in args.case:
        source = Path(work) / "projects/typedCollections/Main.moi"
        for module, statement in [
            ("collections.tree.Tree", 'let t = Tree<int, string>((a: int, b: int) -> a < b) t.put("bad", "x")'),
            ("collections.tree.Tree", 'let t = Tree<int, string>((a: int, b: int) -> a < b) t.put(1, 9)'),
            ("collections.heap.MinHeap", 'let h = MinHeap<int, string>((a: int, b: int) -> a < b) h.insert(true, "x")'),
            ("collections.heap.MinHeap", 'let h = MinHeap<int, string>((a: int, b: int) -> a < b) h.insert(2, 3)'),
            ("meta.SyntaxTree", 'let tree = SyntaxTree<string>() tree.add(-1, 0, 1, 42)'),
            ("collections.array.Array", 'let outer = Array<Array<string>>() outer.append(Array<int>())'),
            ("collections.map.HashMap", 'let m = HashMap<string, int>((s: string) -> 0) m.put(7, 1)'),
            ("collections.set.HashSet", 'let s = HashSet<string>((key: int) -> key)'),
            ("algorithms.search.LinearSearch", 'let s = LinearSearch<string>() s.indexOf(["x"], 2)'),
            ("testing.assertions.Assertions", 'let test = Assertions(0, 0) test.assertEqual("a", 1)'),
            ("flow.Flow", 'let f = Flow.from(["s"]) f.map((n: int) -> n + 1)'),
            ("flow.Flow", 'let f = Flow.from(["s"]) f.filter((n: int) -> true)'),
            ("flow.Flow", 'let f = Flow.from(["s"]) f.sorted((a: int, b: int) -> a < b)'),
            ("collections.stack.Stack", 'let s = Stack<string>() s.push(1)'),
            ("collections.queue.Queue", 'let q = Queue<bool>() q.enqueue(1)'),
            ("collections.tree.Tree", 'let t = Tree<string, int>((a: int, b: int) -> a < b)'),
        ]:
            source.write_text(f"""package example
import moilang.library.{module}
func main(): int {{ {statement} return 0 }}
""", encoding="utf-8")
            result = subprocess.run([args.compiler, "run", source], text=True,
                                    capture_output=True, timeout=30)
            diagnostic = result.stdout + result.stderr
            if result.returncode != 1 or "MOISL4007" not in diagnostic or "Main.moi:3:" not in diagnostic:
                raise SystemExit(f"expected incompatible argument in {statement}\n{diagnostic}")
        print("typed collection argument checks ok")

    if not args.case:
        for domain, contract, arguments, mutation in [
            ("map", "Map", "int, int", "put(1, 2)"),
            ("list", "List", "int", "add(1)"),
        ]:
            source = Path(work) / "projects/genericCollections/Main.moi"
            source.write_text(f"""package example
import moilang.library.collections.{domain}.{contract}
func write(source: {contract}<{arguments}>): void {{ source.{mutation} }}
func main(): int {{ return 0 }}
""")
            result = subprocess.run([args.compiler, "run", source], text=True,
                                    capture_output=True, timeout=30)
            diagnostic = result.stdout + result.stderr
            if result.returncode != 1 or "MOISL3001" not in diagnostic or "Main.moi:3:" not in diagnostic:
                raise SystemExit(f"expected rejection of {contract} mutation on line 3\n{diagnostic}")
            print(contract, "read-only mutation rejected")
