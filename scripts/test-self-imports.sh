#!/bin/sh
# Validate manifest-backed import resolution in the transitional self-build.
set -eu

compiler=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
mkdir -p "$2"
build=$(cd "$2" && pwd)
probe="$build/invalid-self-import"
mkdir -p "$probe"
cp -R bootstrap "$probe/"
python3 -c 'from pathlib import Path; p=Path(__import__("sys").argv[1]); source=p.read_text(); p.write_text(source.replace("package mois.compiler.source\n", "package mois.compiler.source\nimport mois.compiler.missing\n", 1))' "$probe/bootstrap/src/source/SourceJoin.moi"
if (cd "$probe" && SNL_OUTPUT="$probe/out.mlbc" "$compiler" --self-build > "$probe/output.txt" 2>&1); then
    echo "expected unresolved compiler import failure"
    exit 1
fi
grep -Fqx 'error[MOISL6009]: unresolved compiler import `mois.compiler.missing` in bootstrap/src/source/SourceJoin.moi' "$probe/output.txt"
echo "self import resolution ok"
