#!/bin/sh
# Validate self-build import resolution through ProjectResolver.
set -eu

compiler=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
mkdir -p "$2"
build=$(cd "$2" && pwd)
probe="$build/invalid-self-import"
mkdir -p "$probe"
cp -R bootstrap "$probe/"
python3 -c 'from pathlib import Path; p=Path(__import__("sys").argv[1]); source=p.read_text(); p.write_bytes(source.replace("package mois.compiler.source\n", "package mois.compiler.source\nimport mois.compiler.missing\n", 1).encode())' "$probe/bootstrap/src/source/SourceJoin.moi"
if (cd "$probe" && SNL_OUTPUT="$probe/out.mlbc" "$compiler" --self-build > "$probe/output.txt" 2>&1); then
    echo "expected unresolved compiler import failure"
    exit 1
fi
tr -d '\r' < "$probe/output.txt" | grep -Fqx 'error[MOISL6009]: cannot resolve import `mois.compiler.missing` at line 2, span 36..57 in bootstrap/src/source/SourceJoin.moi'
echo "self import resolution ok"
