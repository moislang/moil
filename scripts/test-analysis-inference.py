"""Check the additive type snapshot, UTF-8 spans and legacy schema behavior."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile


def analyze(path, schema=None, status=0):
    cmd = [sys.argv[1], "analyze", path]
    if schema is not None:
        cmd.extend(["--schema-version", str(schema)])
    run = subprocess.run(cmd, capture_output=True, env=env, timeout=60)
    assert run.returncode == status, (cmd, run.stderr, run.stdout)
    return run.stdout


with tempfile.TemporaryDirectory() as work:
    env = dict(os.environ, TMP=work, TEMP=work)
    fixture = Path("bootstrap/fixtures/GenericCalls.moi")
    path = Path(work) / "Main.moi"
    source = "// ação\n".encode() + fixture.read_bytes()
    path.write_bytes(source)
    assert analyze(path) == analyze(path, 1)
    data = analyze(path, 5)
    assert data == analyze(path, 5)
    snapshot = json.loads(data)
    assert snapshot["schemaVersion"] == 5
    legacy = json.loads(analyze(path, 4))
    snapshot["schemaVersion"] = 4
    table = snapshot.pop("types")
    assert [row["id"] for row in table] == list(range(1, len(table) + 1))
    names = {row["id"]: row["text"] for row in table}
    locals_by_name = {}
    for row in snapshot.pop("typedLocals"):
        name = source[row["start"]:row["end"]].decode()
        locals_by_name[name] = names[row["typeId"]]
    assert locals_by_name["pair"] == "Pair<string, int32>"
    assert locals_by_name["box"] == locals_by_name["copy"] == "Box<Pair<string, int32>>"
    assert locals_by_name["fromResult"] == "Empty<int32>"
    expressions = snapshot.pop("expressions")
    assert all(0 <= row["start"] < row["end"] <= len(source) and
               0 <= row["typeId"] <= len(table) for row in expressions)
    assert any(row["start"] == source.rindex(b"choose") and
               names.get(row["typeId"]) == "int32" for row in expressions)
    assert snapshot == legacy
    path.write_text("class Empty<T> {}\nfunc main(): int { let bad = Empty() return 0 }\n")
    broken = json.loads(analyze(path, 5, status=1))
    assert any(d["code"] == 4031 for d in broken["diagnostics"]), broken
    analyze(path, 6, status=2)
    print("schema 5 inference checks ok")
