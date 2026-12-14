"""Exercise Console.readln with stdin still open, then test EOF and CRLF."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
fixture = root / "bootstrap/fixtures/ConsoleInput.moi"
compiler = sys.argv[1]
commands = [[compiler, "run", str(fixture)]]
if len(sys.argv) > 2:
    commands.append([sys.argv[2]])

for command in commands:
    with subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          bufsize=0) as process:
        try:
            process.stdin.write("João\n".encode())
            if os.name == "posix":
                import select
                for expected in [b"Nome?\n", "Olá, João!\n".encode()]:
                    assert select.select([process.stdout], [], [], 10)[0], "blocked before EOF"
                    assert process.stdout.readline() == expected
            rest = b"\r\n" + b"x" * 8192 + b"\r\n last "
            output, _ = process.communicate(rest, timeout=10)
            expected = b"[]\n[" + b"x" * 8192 + b"]\n[ last ]\n"
            if os.name != "posix":
                expected = "Nome?\nOlá, João!\n".encode() + expected
            assert process.returncode == 0 and output == expected
        finally:
            if process.poll() is None:
                process.kill()
    output = subprocess.check_output(command, input=b"", timeout=10)
    assert output == "Nome?\nOlá, !\n[]\n[]\n[]\n".encode()

with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / "Input.moi"
    for imports, expr in [("", "Console.readln()"), ("import moilang.library.io.Console", "Console.readln(1)"),
                          ("", "readBytes(123)"), ("", 'read_bytes("file")')]:
        path.write_text(f"package demo\n{imports}\nfunc main(): int {{ let x = {expr} return 0 }}\n")
        result = subprocess.run([compiler, "build", str(path), "-o", str(path.with_suffix(".mlbc"))],
                                capture_output=True, timeout=10)
        assert result.returncode != 0 and b"MOISL" in result.stdout + result.stderr, expr
print("PASS console input")
