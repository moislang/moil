#!/bin/sh
# Exercise the installed library in separate VM and native working directories.
set -eu
artifacts=false
if [ "${1:-}" = --executable ]; then
    artifacts=native
    case "$2" in /*) executable=$2 ;; *) executable="$PWD/$2" ;; esac
    set -- "$executable"
elif [ "${1:-}" = --artifacts ]; then
    artifacts=true
    shift
    case "$2" in /*) image=$2 ;; *) image="$PWD/$2" ;; esac
    case "$3" in /*) executable=$3 ;; *) executable="$PWD/$3" ;; esac
fi
cli=$(command -v "${1:-moil}")
case "$cli" in /*) ;; *) cli="$PWD/$cli" ;; esac
root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/moil-files.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
unset MOIL_LIBRARY_ROOT
cd "$work"
if [ "$artifacts" = false ]; then
    cp "$root"/bootstrap/fixtures/projects/checkedFiles/* .
    image="$work/read.mlbc"
    executable="$work/read"
    "$cli" build Main.moi -o "$image"
    "$cli" build Main.moi --native -o "$executable"
fi
checkFiles() (
    mode=$1
    shift
    mkdir "$mode"
    cd "$mode"
    printf abc >known
    chmod 640 known
    TZ=UTC touch -t 202001020304.05 known
    ln -s known linked
    ln -s missing dangling
    set -- "$@" --metadata yes
    if command -v truncate >/dev/null 2>&1; then
        truncate -s 4294967297 sparse
        set -- "$@" --sparse yes
    elif command -v mkfile >/dev/null 2>&1; then
        mkfile -n 4294967297 sparse
        set -- "$@" --sparse yes
    fi
    touch denied
    chmod 000 denied
    if [ ! -r denied ]; then
        set -- "$@" --denied denied
    else
        echo "SKIP access denial ($mode): host can read a mode-000 file"
    fi
    if [ -c /dev/full ]; then set -- "$@" --full yes; fi
    # Both the successful and failing read loops exceed this limit.
    ulimit -n 48
    result=0
    MOIS_MEMORY_REPORT=1 "$@" 2>report || result=$?
    if [ "$result" != 42 ]; then
        cat report >&2
        echo "$mode returned $result" >&2
        exit 1
    fi
    grep -F 'live blocks 0, live bytes 0' report
    test "$(wc -c <ação.bin)" -eq 65539
)
checkFiles native "$executable"
if [ "$artifacts" = native ]; then exit 0; fi
checkFiles vm "$cli" "$image" run
cmp vm/ação.bin native/ação.bin
echo 'PASS checked files'
if [ "$artifacts" = true ]; then exit 0; fi

# Compile a separate test executable against an isolated runtime. No
# fault-injection switch or test code is present in installed binaries.
mkdir -p probe/bootstrap/runtime
cp "$root/bootstrap/runtime-modules.list" probe/bootstrap/
cp "$root"/bootstrap/runtime/*.moi probe/bootstrap/runtime/
cp "$root/bootstrap/fixtures/fileTransfers/TransferProbe.moi" probe/bootstrap/runtime/
printf '\nbootstrap/runtime/TransferProbe.moi\n' >>probe/bootstrap/runtime-modules.list
sed -e 's/let closed = System.close(/let closed = TransferProbe.close(/' \
    -e 's/System.read(descriptor, buffer + 8 + length, capacity - length)/TransferProbe.read(descriptor, buffer + 8 + length, capacity - length)/' \
    "$root/bootstrap/runtime/Host.moi" >probe/bootstrap/runtime/Host.moi
sed 's/System.write(descriptor, address + written/TransferProbe.write(descriptor, address + written/' \
    "$root/bootstrap/runtime/Runtime.moi" >probe/bootstrap/runtime/Runtime.moi
cp "$root/bootstrap/fixtures/fileTransfers/Failures.moi" .
MOIL_RUNTIME_ROOT="$work/probe" "$cli" build Failures.moi --native -o probe-test
printf x >one
result=0
MOIS_MEMORY_REPORT=1 ./probe-test 2>probe-report || result=$?
test "$result" = 42 || { cat probe-report >&2; echo "transfer probe returned $result" >&2; exit 1; }
grep -F 'live blocks 0, live bytes 0' probe-report
echo 'PASS short transfers, interrupted read and delayed close failure'
