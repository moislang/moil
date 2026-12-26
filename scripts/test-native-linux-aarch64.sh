#!/usr/bin/env bash
# The build host emits assembly and a VM oracle. The ARM runner needs only
# binutils and the emitted artifacts, without a compiler or installed SDK.
set -euo pipefail
phase=${1:?expected emit, run or all}
dir=${2:?missing fixture directory}
compiler=${3:-}
target=aarch64-unknown-linux-gnu
fixtures=(Hello NumericVm NumericFlow NativeCalls VmCalls VmComposite VmEquality
          StaticMethods VmArrayPop VmArrayPopString InterfaceDispatch TraitDispatch NativeMemory)

record() {
    local output=$1 status=0
    shift
    "$@" > "$output.stdout" || status=$?
    printf '%s\n' "$status" > "$output"
    sed 's/\r$//' "$output.stdout" >> "$output"
}

emit() {
    local name base source
    mkdir -p "$dir"
    for name in "${fixtures[@]}"; do
        source="bootstrap/fixtures/$name.moi"
        base="$dir/$name-linux"
        # Project mode loads imported library sources such as ProcessArguments.
        "$compiler" build "$source" -o "$base.mlbc"
        record "$base.expected" "$compiler" "$base.mlbc" run alpha beta
        "$compiler" build "$source" --emit-asm "$target" -o "$base.s"
        echo "Emitted $name for $target"
    done
}

runNative() {
    local name base
    for name in "${fixtures[@]}"; do
        base="$dir/$name-linux"
        as "$base.s" -o "$base.o"
        ld -static -e _start "$base.o" -o "$base"
        record "$base.actual" "$base" alpha beta
        diff -u "$base.expected" "$base.actual"
        echo "Linux AArch64 differential passed for $name"
    done
}

case "$phase" in
    emit) emit ;;
    run) runNative ;;
    all) emit; runNative ;;
    *) echo "Expected emit, run or all" >&2; exit 2 ;;
esac
