#!/bin/sh
# Compare the self-build entrypoint with an explicit project import build.
set -eu

compiler=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
toolchain_path=$(command -v "$3")
toolchain=$(cd "$(dirname "$toolchain_path")" && pwd)/$(basename "$toolchain_path")
mkdir -p "$2"
build=$(cd "$2" && pwd)
probe=$(mktemp -d "$build/project-closure.XXXXXX")
mkdir -p "$probe/scratch"
cp -R bootstrap "$probe/"
awk -F'|' '{print $1}' bootstrap/compiler-modules.list > "$probe/modules.list"
python3 -c 'from pathlib import Path; p=Path(__import__("sys").argv[1]); source=p.read_text(); marker="import mois.compiler.app\n"; p.write_text(source if marker in source else source.replace("package mois.compiler.app\n", "package mois.compiler.app\n" + marker, 1))' "$probe/bootstrap/src/app/Main.moi"

if ! (cd "$probe" && TMPDIR="$probe/scratch" SNL_OUTPUT="$probe/self.mlbc" "$compiler" --self-build > "$probe/self.log" 2>&1); then
    cat "$probe/self.log"
    exit 1
fi
if ! (cd "$probe" && TMPDIR="$probe/scratch" MOIS_MODULE_MANIFEST="$probe/modules.list" "$compiler" build bootstrap/src/app/Main.moi --root-package mois.compiler -o "$probe/project.mlbc" > "$probe/project.log" 2>&1); then
    cat "$probe/project.log"
    exit 1
fi
cmp "$probe/self.mlbc" "$probe/project.mlbc"
if ! (cd "$probe" && TMPDIR="$probe/scratch" MOIS_MODULE_MANIFEST="$probe/modules.list" "$toolchain" run-mlbc "$probe/project.mlbc" build bootstrap/src/app/Main.moi --root-package mois.compiler -o "$probe/project-stage2.mlbc" > "$probe/stage2.log" 2>&1); then
    cat "$probe/stage2.log"
    exit 1
fi
cmp "$probe/project.mlbc" "$probe/project-stage2.mlbc"

# The manifest supplies files to the SnBC host. Its line order must not
# prevent type names from resolving across modules.
awk '{ lines[NR] = $0 } END { for (i = NR; i > 0; i--) print lines[i] }' "$probe/bootstrap/compiler-modules.list" > "$probe/reversed.list"
cp "$probe/reversed.list" "$probe/bootstrap/compiler-modules.list"
if ! (cd "$probe" && TMPDIR="$probe/scratch" SNL_OUTPUT="$probe/reversed.mlbc" "$compiler" --self-build > "$probe/reversed.log" 2>&1); then
    cat "$probe/reversed.log"
    exit 1
fi
if ! (cd "$probe" && TMPDIR="$probe/scratch" MOIL_SELF_BUILD=1 SNL_OUTPUT="$probe/reversed-stage2.mlbc" "$toolchain" run-mlbc "$probe/reversed.mlbc" > "$probe/reversed-stage2.log" 2>&1); then
    cat "$probe/reversed-stage2.log"
    exit 1
fi
cmp "$probe/reversed.mlbc" "$probe/reversed-stage2.mlbc"
"$compiler" bootstrap/fixtures/ForwardEnum.moi "$probe/forward-enum.mlbc"
if "$compiler" bootstrap/fixtures/InvalidDuplicateTypes.moi "$probe/duplicate-types.mlbc" > "$probe/duplicate-types.log" 2>&1; then
    echo "duplicate type declaration was accepted" >&2
    exit 1
fi
grep -Fq 'MOISL2001' "$probe/duplicate-types.log"
test ! -e "$probe/duplicate-types.mlbc"
echo "self-build, project closure, permuted manifest and fixed point agree: $probe"
