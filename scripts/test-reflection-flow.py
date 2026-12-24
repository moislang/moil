"""Exercise compiler intrinsics and Flow through an installed moil CLI."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
from statistics import median
import subprocess
from tempfile import TemporaryDirectory
from time import perf_counter

fixtures = Path(__file__).resolve().parents[1] / "bootstrap/fixtures"
parser = argparse.ArgumentParser()
parser.add_argument("moil")
parser.add_argument("--native", action="store_true")
parser.add_argument("--benchmark", action="store_true")
args = parser.parse_args()
cli = str(Path(shutil.which(args.moil) or args.moil).resolve())


def run(*command, success=True):
    result = subprocess.run(command, cwd=work, text=True, capture_output=True,
                            env=dict(os.environ, MOIS_MEMORY_REPORT="1") if command[0] != cli else None,
                            timeout=30)
    if (result.returncode == 0) != success:
        raise AssertionError((command, result.returncode, result.stdout[-500:], result.stderr[-500:]))
    if command[0] != cli:
        assert "live blocks 0, live bytes 0" in result.stderr, result.stderr
    return result


def compile_native(source):
    binary = work / source.stem
    run(cli, "build", source, "--native", "-o", binary)
    return binary


def reject(source, code):
    path = work / "Invalid.moi"
    path.write_text(source)
    error = run(cli, "run", path, success=False)
    assert "MOISL" + str(code) in error.stdout + error.stderr, error
    report = json.loads(run(cli, "analyze", path, "--schema-version", "4", success=False).stdout)
    assert code in [d["code"] for d in report["diagnostics"]], report["diagnostics"]


def benchmark():
    for mode, expr in [
        ("fused", "Flow.from(data).filter(even).map(doubleValue).sum()"),
        ("materialized", "Flow.from(Flow.from(data).filter(even).toArray()).map(doubleValue).sum()")
    ]:
        path = work / "Bench.moi"
        path.write_text(flow.read_text().split("func main()")[0] + """
func main(): int {
    var data: int[] = []
    var i = 0
    while i < 50000 { data.push(i % 100); i = i + 1 }
    if """ + expr + """ != 2450000 { return 1 }
    return 0
}
""")
        binary = compile_native(path)
        times = []
        for _ in range(5):
            start = perf_counter()
            result = run(binary)
            times.append(perf_counter() - start)
        print(mode, round(median(times) * 1000, 2), "ms median including startup",
              re.search(r"peak bytes \d+", result.stderr).group())


with TemporaryDirectory() as directory:
    work = Path(directory)
    reflection = fixtures / "projects/reflection/Main.moi"
    flow = fixtures / "projects/flow/Main.moi"
    for source, expected in [
        (reflection, "User name title Reflect true false true 42 Ana -1 4 name=Ana;age=42; id=7;"),
        (flow, "1 4 8 8 12"),
        (fixtures / "FlowCollections.moi", ""),
        (fixtures / "PolymorphicCollections.moi", ""),
        (fixtures / "CallableFlow.moi", ""),
        (fixtures / "GenericFlow.moi", ""),
        (fixtures / "MemberReferences.moi", ""),
        (fixtures / "GenericTasks.moi", "7 a b oka okb yes"),
        (fixtures / "InstanceReflection.moi", ""),
    ]:
        outputs = [run(cli, "run", source).stdout]
        if args.native:
            outputs.append(run(compile_native(source)).stdout)
        for output in outputs:
            values = output.split()
            if source == flow:
                values.sort(key=int)
            if source.name == "GenericTasks.moi":
                values.sort()
            assert values == expected.split(), (source, output)
    # The standalone analyzer does not load library imports. Compile these
    # through the project resolver and check the user-facing diagnostic.
    invalid = work / "BadReference.moi"
    references = (fixtures / "MemberReferences.moi").read_text()
    unsafe = """package example
import moilang.library.flow.Flow
trait LocalOnly {}
class Secret { public var name: string = "invalid" }
impl LocalOnly for Secret {}
func main(): int {
    let secret = Secret()
    Flow.from(["a"]).parallelForEach(1, (s) -> { secret.name = s })
    return 0
}
"""
    for program, code in [
        (references.replace("User::name", "User::secret"), 4038),
        (references.replace("User::label", "User::hidden"), 4038),
        (references.replace("user::name", "user::missing"), 4038),
        (references.replace("key.get(user)", 'key.get("wrong")'), 4007),
        (unsafe, 5003),
        (unsafe.replace('Flow.from(["a"]).parallelForEach(1, (s) -> { secret.name = s })',
                        'Flow.from([secret]).parallelForEach(2, (s) -> { s.name = "x" })'), 5003),
    ]:
        invalid.write_text(program)
        error = run(cli, "run", invalid, success=False)
        assert f"MOISL{code}" in error.stdout + error.stderr, error
        assert "BadReference.moi:" in error.stdout + error.stderr, error

    car = "package example\nclass Car : Automobile {}\ninterface Automobile { method beep(); }\nfunc main(): int { return 0 }\n"
    reject(car, 4012)
    reject(car.replace("{}", "{ private method beep() {} }"), 4012)
    for keyword in ("extends", "implements"):
        reject(car.replace(": Automobile", keyword + " Automobile"), 4036)
    callback = "package example\nfunc main(): int { let f = (x) -> x + 1 return f(true) }\n"
    reject(callback, 4007)
    reject(callback.replace("f(true)", "f()"), 4006)
    reject(callback.replace("x + 1", "x"), 4031)
    reject("""package example
trait Exclusive {}
class Box { public var value: int = 42 }
impl Exclusive for Box {}
func main(): int {
    let box = Box()
    let f = () -> box.value
    return f()
}
""", 4037)
    # Prove literal queries have the exact cost of the constants they replace.
    probe = work / "Projection.moi"
    query = """package example
class Meta { public var unusedName: int = 7 public var fieldName: int = 2 }
func main(): int {
    let obj = Meta()
    if obj.fieldsOf()[1] != "fieldName" { return 1 }
    if obj.hasField("unusedName") == false { return 2 }
    return obj.fieldsOf().len() + obj.sizeOf()
}
"""
    probe.write_text(query)
    run(cli, "build", probe, "-o", work / "projection.mlbc")
    probe.write_text(query.replace("obj.fieldsOf()[1]", '"fieldName"')
                     .replace('obj.hasField("unusedName")', "true")
                     .replace("obj.fieldsOf().len()", "2").replace("obj.sizeOf()", "8"))
    run(cli, "build", probe, "-o", work / "constants.mlbc")
    assert (work / "projection.mlbc").read_bytes() == (work / "constants.mlbc").read_bytes()
    reject(query.replace("obj.sizeOf()", "obj.sizeOf(1)"), 4034)
    reject(query.replace("obj.sizeOf()", 'obj.get<int>(obj.typeOf(), 0)'), 4035)
    source = reflection.read_text()
    reject(source.replace("@Reflect", ""), 4035)
    reject(source.replace("import moilang.library.reflection.Reflection", ""), 4034)
    reject(source.replace("let value = User()", "let value = User() comptime for field in value.fieldsOf() {}"), 4043)
    for operation in ['read_bytes("file")', 'readBytes("file")', 'write_bytes("file", [1])',
                      'read_dir(".")', 'runProgram("example")', 'taskError(0)', 'fileStat(".")']:
        reject(f"package mois.compiler\nfunc main(): int {{ {operation} return 0 }}\n", 4043)
    reject(source.replace("Reflection.hasField<User>(key)", "Reflection.hasField<User>(42)"), 4034)
    # Partial declarations used to leave function tables of different lengths.
    broken = work / "Partial.moi"
    broken.write_text("public static method keys<K, V>(data: Tree<K, V>): Flow<K> {}\n"
                      "public method forEach(sink: func(T) -> void): int {}\n")
    report = json.loads(run(cli, "analyze", broken, "--schema-version", "4", success=False).stdout)
    assert report["diagnostics"]
    reject("package example\nclass Owner { private var id: int = 0 }\n"
           "class Other { public static method read(x: Owner): int { return x.id } }\n"
           "func main(): int { return 0 }\n", 4023)
    if args.native:
        for case in ("FlowProgress.moi", "GenericTaskProgress.moi"):
            binary = compile_native(fixtures / case)
            for _ in range(10):
                run(binary)
                for number in (1, 2):
                    assert (work / f"{number}.ok").read_text() == "42"
                    for suffix in ("ready", "ok"):
                        (work / f"{number}.{suffix}").unlink()
    if args.benchmark:
        benchmark()
    print("Reflection and Flow checks passed")
