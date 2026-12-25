"""Check source-level library boundaries, including transitive imports."""
import argparse
from collections import defaultdict
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from library_intrinsics import hostCalls

ROOT = Path(__file__).resolve().parents[1] / "bootstrap/library"
PREFIX = "moilang.library."
INTRINSICS = {"runtime.Runtime", "io.Console", "reflection.Reflection"}
PORTABLE = {"core", "math", "binary", "collections", "algorithms", "embedded",
            "text", "encoding", "time", "testing", "archive", "hash",
            "serialization", "database"}
HOST = {"runtime", "io", "system", "net", "concurrency", "cli", "logging"}
# These packages are independent of the filesystem and console adapters.
PORTABLE_IO = ("io.stream.", "io.path.")
# The civil types expose now() as well as injected nowWith(). Restrict
# their exception to the one clock adapter, even through transitive imports.
CLOCK_CLIENTS = {"time.LocalDate", "time.LocalTime", "time.LocalDateTime",
                 "time.OffsetDateTime", "time.SystemClock"}
# Existing modules containing implementation helpers in addition to the entry type.
HELPERS = {
    "flow.Flow": {"FlowBatch"},
    "text.Regex": {"RegexProgram"},
}


def portableDependencies(edges, calls):
    for name in sorted(edges):
        domain = name.partition(".")[0]
        if domain not in PORTABLE and not name.startswith(PORTABLE_IO):
            continue
        queue = [[name]]
        seen = {name}
        for chain in queue:
            current = chain[-1]
            for call in sorted(calls.get(current, ())):
                if call == "wallClock" and current == "time.SystemClock" and name in CLOCK_CLIENTS:
                    continue
                yield "forbidden host call: " + " -> ".join(chain + [call])
            for other in sorted(edges.get(current, ())):
                if other in seen:
                    continue
                seen.add(other)
                route = chain + [other]
                otherDomain = other.partition(".")[0]
                host = otherDomain in HOST and not other.startswith(PORTABLE_IO)
                if host or (domain == "core" and otherDomain != "core"):
                    yield "forbidden dependency: " + " -> ".join(route)
                else:
                    queue.append(route)


def check(root):
    sources = sorted(root.rglob("*.moi"))
    if not sources:
        raise ValueError(f"no library sources under {root}")
    graph = defaultdict(set)
    edges = defaultdict(set)
    calls = {}
    errors = []
    names = {".".join(p.relative_to(root).with_suffix("").parts) for p in sources}
    for path in sources:
        name = ".".join(path.relative_to(root).with_suffix("").parts)
        package, _, stem = name.rpartition(".")
        domain = name.split(".")[0]
        graph[domain]
        text = path.read_text(encoding="utf-8")
        edges[name]
        calls[name] = hostCalls(text)
        if re.findall(r"^\s*package\s+([\w.]+)", text, re.M) != [PREFIX + package]:
            errors.append(f"{path}: expected package {PREFIX}{package}")
        types = set(re.findall(r"^(?:public +)?(?:class|trait|interface|enum|struct) +(\w+)", text, re.M))
        factory = re.search(rf"^public func {re.escape(stem)}<T>\([^)]*\): Option<T> ", text, re.M) if name in {"core.Some", "core.None"} else None
        if (stem not in types and not factory) or not re.fullmatch("[A-Z][a-zA-Z0-9]*", stem):
            errors.append(f"{path}: expected PascalCase declaration matching filename")
        if stem.endswith("Error") and stem != "Error":
            # The compiler checks method signatures. Also require an explicit
            # relationship with the standard trait at the package boundary.
            declaration = re.search(rf"^(?:public +)?(?:class|struct) +{stem}\b([^\n{{]*)", text, re.M)
            if declaration:
                parents = declaration.group(1)
                inline = re.search(r"(?:^|,)\s*Error\s*(?:,|$)", parents.partition(":")[2])
                separate = re.search(rf"^impl\s+Error\s+for\s+{stem}\b", text, re.M)
                imported = re.search(r"^import\s+moilang\.library\.core\.Error\s*$", text, re.M)
                if not (inline or separate) or (domain != "core" and not imported):
                    errors.append(f"{path}: implement moilang.library.core.Error")
        if domain in {"collections", "algorithms", "flow"}:
            for declaration in sorted(types):
                if re.match(r"Int[A-Z]", declaration):
                    errors.append(f"{path}: use a generic type instead of {declaration}")
        for extra in sorted(types - {stem} - HELPERS.get(name, set())):
            errors.append(f"{path}: move {extra} to its own module")
        for target in re.findall(r"^\s*import\s+([^\s;]+)", text, re.M):
            dep = target[len(PREFIX):]
            if not target.startswith(PREFIX) or dep not in names | INTRINSICS:
                errors.append(f"{path}: unresolved library import {target}")
                continue
            other = dep.split(".")[0]
            edges[name].add(dep)
            if domain != other:
                graph[domain].add(other)
            if name.startswith("embedded.") and not name.startswith("embedded.simulation.") and dep.startswith("embedded.simulation."):
                errors.append(f"{path}: hardware-independent code imports a simulator")
    visited = set()

    def visit(node, chain):
        if node in chain:
            errors.append("domain cycle: " + " -> ".join(chain + [node]))
        elif node not in visited:
            visited.add(node)
            for other in sorted(graph.get(node, ())):
                visit(other, chain + [node])

    for domain in sorted(graph):
        visit(domain, [])
    errors.extend(portableDependencies(edges, calls))
    if errors:
        raise ValueError("\n".join(errors))
    return len(sources), len(graph)


def test():
    from tempfile import TemporaryDirectory
    with TemporaryDirectory() as directory:
        root = Path(directory)
        def module(domain, target=""):
            path = root / domain / "Sample.moi"
            path.parent.mkdir(exist_ok=True)
            imports = f"import {PREFIX}{target}.Sample\n" if target else ""
            path.write_text(f"package {PREFIX}{domain}\n{imports}class Sample {{}}\n")
        module("binary", "text")
        module("text")
        module("io")
        check(root)
        for target, expected in [("binary", "domain cycle"), ("io", "binary.Sample -> text.Sample -> io.Sample"),
                                 ("missing", "unresolved library import")]:
            module("text", target)
            try:
                check(root)
            except ValueError as error:
                if expected not in str(error):
                    raise
            else:
                raise AssertionError(expected)
        module("text")
        for package in sorted(PORTABLE):
            module(package, "io")
            try:
                check(root)
            except ValueError as error:
                if f"{package}.Sample -> io.Sample" not in str(error):
                    raise
            else:
                raise AssertionError(f"accepted host I/O from {package}")
            module(package)
        stream = root / "io/stream/Sample.moi"
        stream.parent.mkdir()
        stream.write_text(f"package {PREFIX}io.stream\nclass Sample {{}}\n")
        module("archive", "io.stream")
        check(root)
        stream.write_text(f"package {PREFIX}io.stream\nimport {PREFIX}io.Console\nclass Sample {{}}\n")
        try:
            check(root)
        except ValueError as error:
            if "archive.Sample -> io.stream.Sample -> io.Console" not in str(error):
                raise
        else:
            raise AssertionError("accepted transitive host access through a stream")
        stream.write_text(f"package {PREFIX}io.stream\nclass Sample {{}}\n")
        if hostCalls('// wallClock("")\n"registryIO(" /* readChecked() */'):
            raise AssertionError("counted examples in strings or comments as host calls")
        clock = root / "time/SystemClock.moi"
        clock.write_text(f'package {PREFIX}time\nclass SystemClock {{ method read() {{ wallClock("") }} }}\n')
        check(root)
        (root / "time/Sample.moi").write_text(
            f"package {PREFIX}time\nimport {PREFIX}time.SystemClock\nclass Sample {{}}\n")
        module("archive", "time")
        try:
            check(root)
        except ValueError as error:
            if "archive.Sample -> time.Sample -> time.SystemClock -> wallClock" not in str(error):
                raise
        else:
            raise AssertionError("accepted an implicit transitive clock dependency")
        module("time")
        failure = root / "core" / "SampleError.moi"
        failure.write_text("package moilang.library.core\nclass SampleError {}\n")
        try:
            check(root)
        except ValueError as error:
            if "implement moilang.library.core.Error" not in str(error):
                raise
        else:
            raise AssertionError("accepted an error without the Error trait")
        failure.write_text("package moilang.library.core\nclass SampleError : Error {}\n")
        check(root)
        duplicate = root / "collections" / "IntStack.moi"
        duplicate.parent.mkdir(exist_ok=True)
        duplicate.write_text("package moilang.library.collections\nclass IntStack {}\n")
        try:
            check(root)
        except ValueError as error:
            if "generic type" not in str(error):
                raise
        else:
            raise AssertionError("accepted an integer-only collection")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    test()
    try:
        files, domains = check(args.root)
    except ValueError as error:
        sys.exit(str(error))
    print(f"library architecture ok: {files} files, {domains} domains")
