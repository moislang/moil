#!/usr/bin/env python3
"""Exercise the public image validator and executor with independent wire bytes."""

import argparse
from pathlib import Path
from struct import pack
import subprocess
from tempfile import TemporaryDirectory


def word(n):
    return pack("<I", n)


def instruction(opcode, *operands):
    return bytes([opcode]) + b"".join(map(word, operands))


def integer(n):
    return b"\x01" + pack("<q", n)


def image(code, magic=b"MLBC", arity=0):
    # One pool string, a main function with one local and a second callee.
    pool = word(1) + word(1) + b"x"
    main = word(4) + b"main" + word(0) + word(1) + word(len(code)) + code
    callee = word(1) + b"f" + word(arity) + word(arity) + word(2) + b"\x05\x23"
    return magic + word(1) + word(0) + pool + word(2) + main + callee


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("compiler")
    args = parser.parse_args()
    with TemporaryDirectory() as tmp:
        path = Path(tmp) / "probe.mlbc"

        def check(blob, valid=True, run=False):
            path.write_bytes(blob)
            command = [args.compiler, path] + (["run"] if run else [])
            result = subprocess.run(command, capture_output=True, text=True, timeout=30)
            expected = 42 if run else (0 if valid else 1)
            message = ("valid" if valid else "invalid") + " SnBC image"
            if result.returncode != expected or (not run and result.stdout.strip() != message):
                raise SystemExit(f"{blob.hex()} expected {expected}, got {result.returncode}"
                                 f"\n{result.stdout}{result.stderr}")

        ret = b"\x23"
        for magic in (b"MLBC", b"SNBC"):
            code = integer(-1) + integer(43) + b"\x0c" + ret
            check(image(code, magic))
            check(image(code, magic), run=True)
        check(image(b"\x04\x00" + instruction(31, 9) + integer(7) + integer(42) + ret), run=True)
        check(image(integer(42) + instruction(9, 0) + instruction(8, 0) + ret), run=True)

        # Cover every accepted tag. Validation checks instruction structure
        # independently of whether the runtime implements an operation.
        for opcode in range(61):
            if opcode in (10, 11, 34, 44):
                check(image(bytes([opcode]) + bytes(8) + ret), valid=False)
                continue
            if opcode in (4, 45):
                entry = bytes([opcode, 1])
            elif opcode in (1, 2, 33, 36, 42, 53, 54, 55):
                entry = instruction(opcode, 0, 0)
            elif opcode in (3, 8, 9, 30, 31, 32, 37, 38, 39, 43):
                entry = instruction(opcode, 0)
            elif opcode == 57:
                entry = instruction(opcode, 4, 2)
            elif opcode in (59, 60):
                entry = instruction(opcode, 0, 1)
            else:
                entry = bytes([opcode])
            check(image(entry + ret))
            if len(entry) > 1:
                check(image(entry[:-1]), valid=False)
        check(image(instruction(30, 0xFFFFFFFB)))  # A branch back to itself.
        check(image(instruction(57, 38, 1) + ret))
        check(image(instruction(53, 1, 8) + ret, arity=8))
        check(image(instruction(53, 1, 9) + ret, arity=9), valid=False)
        check(image(b""), valid=False)
        check(image(b"\x00"), valid=False)
        for bad in (b"\x3d", b"\xff", b"\x04\x02", b"\x2d\x02",
                    instruction(3, 1), instruction(8, 1), instruction(30, 0xFFFFFFFC),
                    instruction(32, 1), instruction(33, 2, 0), instruction(33, 0, 1),
                    instruction(36, 1, 0), instruction(57, 39, 1), instruction(57, 38, 0), instruction(57, 4, 1),
                    instruction(59, 0, 0), instruction(60, 1, 1)):
            check(image(bad + ret), valid=False)
    print("VM image operand, branch, call and rejection checks passed")


if __name__ == "__main__":
    main()
