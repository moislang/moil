#!/bin/sh
# Invoke an installed driver outside the checkout with no working-tree runtime.
set -eu
cli=$(command -v "${1:-moil}")
case "$cli" in /*) ;; *) cli="$PWD/$cli" ;; esac
root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/moil-cli.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
unset MOIL_RUNTIME_ROOT
cd "$work"
"$cli" --help >help
# Package commands belong exclusively to mpkg, even when it is on PATH.
mkdir package-bin
printf '#!/bin/sh\ntouch invoked-mpkg\n' >package-bin/mpkg
chmod +x package-bin/mpkg
if PATH="$work/package-bin:$PATH" "$cli" pkg --help >pkg.log 2>&1; then exit 1; fi
test ! -e invoked-mpkg
if grep -w pkg help >/dev/null; then exit 1; fi
for word in --native --emit-asm --root-package --schema-version .mlbc; do
    grep -F -e "$word" help >/dev/null
done
cp "$root/bootstrap/fixtures/ConsoleInput.moi" 'Olá mundo.moi'
"$cli" build 'Olá mundo.moi' --native
printf 'Ana\n\nABC\n42\n' | './Olá mundo' >actual
printf 'Nome?\nOlá, Ana!\n[]\n[ABC]\n[42]\n' >expected
cmp actual expected
"$cli" build 'Olá mundo.moi' -o check.mlbc
printf 'Ana\n\nABC\n42\n' | "$cli" check.mlbc run >vm
cmp vm expected
"$cli" build 'Olá mundo.moi' --emit-asm aarch64-unknown-linux-gnu -o linux.s
grep -F '.globl _start' linux.s >/dev/null
"$cli" build --native "$root/bootstrap/fixtures/projects/app/App.moi" -o app
status=0
./app >result || status=$?
test "$status" = 42
grep -Fx 'project app ok' result
mkdir 'native cases'
cp "$root/bootstrap/fixtures/TestCommandProbe.moi" 'native cases/selection.test.moi'
sed '/^library.paths/d' "$root/bootstrap/fixtures/projects/cliOptions/moislang.properties" >'native cases/moislang.properties'
printf 'library.paths = %s\n' "$root/bootstrap/library" >>'native cases/moislang.properties'
"$cli" test 'native cases' --native --filter exact
status=0
"$cli" test 'native cases' --native --filter 'exact suffix' || status=$?
test "$status" = 1
# The CLI must resolve memory types without a compiler checkout in the CWD.
cp "$root/bootstrap/fixtures/memory/OrbitPointerLocal.moi" Memory.moi
status=0
"$cli" run Memory.moi || status=$?
test "$status" = 42
cp app previous
reject() {
    expected_status=$1
    shift
    status=0
    "$cli" build "$@" >log 2>&1 || status=$?
    test "$status" = "$expected_status" || { cat log; exit 1; }
    cmp app previous
    test -z "$(find . -name '.moil.*' -print)"
}
printf 'package demo\nfunc main() {\n' >bad.moi
reject 1 bad.moi --native -o app
reject 2 bad.moi --native -o
reject 2 bad.moi --native --native
reject 1 bad.moi --native -o bad.moi
reject 1 bad.moi --emit-asm unknown -o app
printf 'package demo\nfunc main(): int { return 0 }\n' >ok.moi
"$cli" run ok.moi
printf 'package demo\nfunc main(): int { return 1 / 0 }\n' >runtime-error.moi
status=0
"$cli" run runtime-error.moi >runtime-error.log 2>&1 || status=$?
test "$status" = 70
grep -F 'runtime error: division by zero' runtime-error.log >/dev/null
mkdir tools
for name in clang ld; do
    printf '#!/bin/sh\nexit 1\n' >"tools/$name"
    chmod +x "tools/$name"
done
PATH="$work/tools:$PATH" reject 1 'Olá mundo.moi' --native -o app
echo 'PASS native CLI'
