"""Check schema 4 loop targets against the declaration bytes of each binding."""

import json
from pathlib import Path
import re
import subprocess
import sys


def check(name, text, declarations, targets, error=0, ignored=()):
    path = Path(sys.argv[2]) / (name + ".moi")
    source = ("package example\n// iteração\n" + text).encode("utf-8")
    path.write_bytes(source)
    result = subprocess.run(
        [sys.argv[1], "analyze", str(path), "--schema-version", "4"],
        capture_output=True, timeout=15,
    )
    assert result.returncode == int(error != 0), (path, result.stdout, result.stderr)
    data = json.loads(result.stdout)
    assert data["schemaVersion"] == 4
    assert {d["code"] for d in data["diagnostics"]} == ({error} if error else set()), path
    occurrences = [m.start() for m in re.finditer(rb"\bitem\b", source)]
    bindings = [{"kind": 10, "start": occurrences[i], "length": 4, "scope": scope}
                for i, scope in declarations]
    assert data["locals"] == bindings, (path, data["locals"])
    excluded = {b["start"] for b in bindings} | {occurrences[i] for i in ignored}
    uses = [offset for offset in occurrences if offset not in excluded]
    assert len(uses) == len(targets), path
    expected = [{"kind": 1, "start": offset, "length": 4, "target": target}
                for offset, target in zip(uses, targets)]
    assert data["uses"] == expected, (path, data["uses"])
    if not error:
        nodes = data["nodes"]
        loops = [node for node in nodes if node["kind"] == 29]
        assert len(loops) == text.count("for item"), path
        for loop in loops:
            # The binding's byte length must never be interpreted as a child node.
            first = loop["firstChild"]
            assert first >= 0 and nodes[first]["kind"] == 4
            body = nodes[first]["nextSibling"]
            assert body >= 0 and nodes[body]["kind"] == 26 and nodes[body]["nextSibling"] == -1
    return data


check("ForNested", """func main(): int {
    let item = 4
    for item in item {
        for item in item { if item == 1 { break } }
        if item == 2 { continue }
    }
    for item in item {}
    return item
}""", [(0, 1), (1, 2), (3, 3), (7, 6)], [1, 2, 3, 2, 1, 1])

check("ForWithoutBody", """func main(): int {
    let item = 4
    for item in item
    return 42
}""", [(0, 1)], [1], 2001, ignored=(1,))

check("ForExpired", """func main(): int {
    for item in [1] {}
    return item
}""", [(0, 2)], [-1], 3001)

recovered = check("ForRecovery", """func previous(): int {
    for item in 10 { return item
func main(): int { return item }""", [(0, 2)], [2, -1], 2001)
assert recovered["scopes"][3]["parent"] == 0
print("analysis for bindings ok")
