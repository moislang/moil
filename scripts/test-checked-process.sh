#!/bin/sh
# Run against an installed CLI or a cross-compiled executable on its target.
set -eu
root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/moil-process.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
unset MOIL_LIBRARY_ROOT MOIL_PROCESS_ABSENT MOIS_MEMORY_REPORT
export MOIL_PROCESS_EMPTY='' MOIL_PROCESS_TEXT='Olá'

checkProcess() (
    mode=$1
    shift
    cd "$work"
    ulimit -n 48
    printf '\nOlá\r\n%0257d\nfim' 0 >input
    printf 'ação' >expected-out
    printf aviso >expected-err
    printf '\377\n' >invalid
    expectStatus() {
        expected=$1
        shift
        status=0
        "$@" || status=$?
        if [ "$status" != "$expected" ]; then
            echo "$mode expected $expected, received $status" >&2
            return 1
        fi
    }
    if ! expectStatus 42 "$@" check '' ação <input >out 2>err; then cat err >&2; exit 1; fi
    cmp expected-out out
    cmp expected-err err
    expectStatus 0 "$@" success
    expectStatus 23 "$@" failure
    MOIL_PROCESS_TEXT=$(printf '\377') expectStatus 6 "$@" environment
    expectStatus 3 "$@" read </dev/null
    # A write-only fd 0 guarantees EBADF even if a host loader would reuse
    # a closed stdin for its own binary. Also test closure on native hosts.
    expectStatus 4 "$@" read 0>/dev/null
    if [ "${MOIL_LOADER_REUSES_STDIN:-0}" != 1 ]; then
        expectStatus 4 "$@" read <&-
    fi
    expectStatus 6 "$@" read <invalid
    expectStatus 7 "$@" write >&-
    if [ -c /dev/full ]; then expectStatus 7 "$@" write >/dev/full; fi
    export MOIS_MEMORY_REPORT=1
    expectStatus 42 "$@" check '' ação <input >out 2>report
    grep -Fq 'live blocks 0, live bytes 0' report
    expectStatus 4 "$@" read 0>/dev/null 2>report
    grep -Fq 'live blocks 0, live bytes 0' report
    expectStatus 7 "$@" write >&- 2>report
    grep -Fq 'live blocks 0, live bytes 0' report
    expectStatus 23 "$@" failure 2>report
    grep -Fq 'live blocks 0, live bytes 0' report
    echo "PASS $mode checked process"
)
if [ "${1:-}" = --vm ]; then
    case "$2" in /*) vm=$2 ;; *) vm="$PWD/$2" ;; esac
    case "$3" in /*) image=$3 ;; *) image="$PWD/$3" ;; esac
    checkProcess vm "$vm" "$image" run
    exit
fi
if [ "${1:-}" = --executable ]; then
    case "$2" in /*) executable=$2 ;; *) executable="$PWD/$2" ;; esac
    checkProcess native "$executable"
    exit
fi
cli=$(command -v "${1:-moil}")
case "$cli" in /*) ;; *) cli="$PWD/$cli" ;; esac
cd "$work"
cp "$root"/bootstrap/fixtures/projects/checkedProcess/* .
"$cli" build Main.moi -o process.mlbc
"$cli" build Main.moi --native -o ./process
checkProcess vm "$cli" "$work/process.mlbc" run
checkProcess native "$work/process"
