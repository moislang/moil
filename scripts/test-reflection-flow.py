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
        ("fused", "Flow.from(data).filter(Even()).map(DoubleValue()).sum()"),
        ("materialized", "Flow.from(Flow.from(data).filter(Even()).toArray()).map(DoubleValue()).sum()")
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
    ]:
        outputs = [run(cli, "run", source).stdout]
        if args.native:
            outputs.append(run(compile_native(source)).stdout)
        for output in outputs:
            values = output.split()
            if source == flow:
                values.sort(key=int)
            assert values == expected.split(), (source, output)
    source = reflection.read_text()
    reject(source.replace("@Reflect", ""), 4035)
    reject(source.replace("import moilang.library.reflection.Reflection", ""), 4034)
    reject(source.replace("field.get(value)", "field.get(1)"), 4034)
    reject(source.replace("Reflection.hasField<User>(key)", "Reflection.hasField<User>(42)"), 4034)
    # Partial declarations used to leave function tables of different lengths.
    broken = work / "Partial.moi"
    broken.write_text("public static method keys<V>(data: Tree<V>): Flow {}\n"
                      "public method forEach(sink: IntConsumer): int {}\n")
    report = json.loads(run(cli, "analyze", broken, "--schema-version", "4", success=False).stdout)
    assert report["diagnostics"]
    reject("package example\nclass Owner { private var id: int = 0 }\n"
           "class Other { public static method read(x: Owner): int { return x.id } }\n"
           "func main(): int { return 0 }\n", 4023)
    if args.native:
        binary = compile_native(fixtures / "FlowProgress.moi")
        for _ in range(10):
            run(binary)
            for number in (1, 2):
                assert (work / f"{number}.ok").read_text() == "42"
                for suffix in ("ready", "ok"):
                    (work / f"{number}.{suffix}").unlink()
    if args.benchmark:
        benchmark()
    print("Reflection and Flow checks passed")
