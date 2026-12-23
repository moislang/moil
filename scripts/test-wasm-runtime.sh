#!/bin/sh
# Exercise installed package resolution in a clean project.
set -eu
cli=$(command -v "${1:-moil}")
case "$cli" in /*) ;; *) cli="$PWD/$cli" ;; esac
root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/moil-wasm.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
unset MOIL_LIBRARY_ROOT MOIL_TEST_MISSING_VALUE
cd "$work"
printf 'root.package=example\n' >moislang.properties
cp "$root/bootstrap/fixtures/WebAssemblyScalar.moi" Scalar.moi
"$cli" build Scalar.moi --wasm -o scalar.wasm
if "$cli" build Scalar.moi --web -o invalid.html >error; then exit 1; fi
test ! -e invalid.html
"$cli" --help >help
grep -F -e "--wasm" help >/dev/null
if grep -F -e "--web" help; then exit 1; fi
if "$cli" build "$root/bootstrap/fixtures/Hello.moi" --wasm -o invalid.wasm >error; then exit 1; fi
grep -F 'MOISL7001' error >/dev/null
test ! -e invalid.wasm
cp "$root/bootstrap/fixtures/WebAssemblyWideLocal.moi" Wide.moi
if "$cli" build Wide.moi --wasm -o invalid.wasm >error; then exit 1; fi
grep -F 'MOISL7001' error >/dev/null
test ! -e invalid.wasm
node <<'JS'
const fs = require('node:fs'), assert = require('node:assert/strict')
const bytes = fs.readFileSync("scalar.wasm")
assert(WebAssembly.validate(bytes))
const compiled = new WebAssembly.Module(bytes)
assert.deepEqual(WebAssembly.Module.imports(compiled), [])
const scalar = new WebAssembly.Instance(compiled).exports
assert.deepEqual(Object.keys(scalar).sort(), ["main", "sum"])
assert.equal(scalar.main(), 42)
assert.equal(scalar.sum(4), 7)
JS
cp "$root/bootstrap/fixtures/projects/runtimeModules/Main.moi" RuntimeModules.moi
"$cli" build RuntimeModules.moi --native -o runtime
checkRuntime() {
    status=0
    output="$work/$1.bin"; shift
    MOIL_TEST_ENV=Olá MOIL_TEST_FILE="$output" "$@" --port 42 || status=$?
    test "$status" = 42 || { echo "Runtime fixture returned $status"; exit 1; }
}
checkRuntime vm "$cli" run RuntimeModules.moi
checkRuntime native ./runtime
echo 'PASS WebAssembly and runtime modules'
