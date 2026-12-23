#!/bin/sh
set -eu
root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/moil-child.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
export MOIL_CHILD_VALUE=parent MOIS_MEMORY_REPORT=1
checkChild() (
    ulimit -n 32
    result=0
    "$@" >"$work/output" 2>"$work/report" || result=$?
    if [ "$result" != 42 ]; then
        cat "$work/output" "$work/report" >&2
        echo "child test returned $result" >&2
        exit 1
    fi
    test ! -s "$work/output"
    grep -Fq 'live blocks 0, live bytes 0' "$work/report"
    test "$MOIL_CHILD_VALUE" = parent
)
if [ "${1:-}" = --executable ]; then
    shift
    checkChild "$@"
    exit
fi
cli=$(command -v "${1:-moil}")
case "$cli" in /*) ;; *) cli="$PWD/$cli" ;; esac
unset MOIL_LIBRARY_ROOT
cd "$work"
cp "$root"/bootstrap/fixtures/projects/childProcess/* .
"$cli" build Main.moi -o child.mlbc
"$cli" build Main.moi --native -o child
checkChild "$cli" "$work/child.mlbc" run
checkChild ./child
"$cli" bundle child.mlbc -o "Portable program"
cmp child.mlbc "Portable program/program.mlbc"
mv "Portable program" relocated
checkChild "$work/relocated/run"
printf 'invalid' >bad.mlbc
if "$cli" bundle bad.mlbc -o bad; then exit 1; fi
test ! -e bad
if "$cli" bundle child.mlbc -o relocated; then exit 1; fi
echo "PASS child process, environment and bundled VM"
