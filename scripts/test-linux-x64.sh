#!/bin/sh
# Run on Linux AMD64. Accept assembly staged by a cross compiler.
set -eu
root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/moil-amd64.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
if [ "${1:-}" = --assembly ]; then
    sourceDir=$(CDPATH= cd "$2" && pwd)
else
    cli=${1:-moil}
    sourceDir=$work
    for fixture in checkedProcess checkedFiles childProcess hostCapture; do
        "$cli" build "$root/bootstrap/fixtures/projects/$fixture/Main.moi" \
            --emit-asm x86_64-unknown-linux-gnu -o "$sourceDir/$fixture.s"
    done
    for fixture in UnaryMethod Hello; do
        "$cli" build "$root/bootstrap/fixtures/$fixture.moi" \
            --emit-asm x86_64-unknown-linux-gnu -o "$sourceDir/$fixture.s"
    done
fi
cd "$work"
for name in Hello UnaryMethod checkedProcess childProcess checkedFiles hostCapture; do
    as --64 "$sourceDir/$name.s" -o "$name.o"
    ld -m elf_x86_64 -static -e _start "$name.o" -o "$name"
done
./Hello >out
printf 'mois bootstrap ok\n' >expected
cmp expected out
result=0
./UnaryMethod || result=$?
test "$result" = 42
sh "$root/scripts/test-checked-process.sh" --executable ./checkedProcess
sh "$root/scripts/test-child-process.sh" --executable ./childProcess
sh "$root/scripts/test-checked-files.sh" --executable ./checkedFiles
result=0
MOIS_MEMORY_REPORT=1 timeout 30 ./hostCapture 2>capture-report || result=$?
test "$result" = 42 || { cat capture-report >&2; echo "capture returned $result" >&2; exit 1; }
grep -Fq 'live blocks 0, live bytes 0' capture-report
test "$(cat capture)" = new
test ! -f capture.next
echo 'PASS Linux x86-64 ELF'
