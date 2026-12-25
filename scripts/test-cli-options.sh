#!/bin/sh
# Capture process boundaries for the Moi suite. The runner owns the assertions.
set -eu
cli=$1
version=$2
shift 2
case "$cli" in /*) ;; *) cli="$PWD/$cli" ;; esac
root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset MOIL_SELF_BUILD
cd "$work"
TEMP=$(pwd -W 2>/dev/null || pwd -P)
TMP=$TEMP
export TEMP TMP

capture() {
    label=$1
    shift
    status=0
    "$cli" "$@" >stdout 2>stderr || status=$?
    printf '%s\n' "$status" >"$label.status"
    tr -d '\r' <stdout >"$label.out"
    tr -d '\r' <stderr >>"$label.out"
}

printf '%s\n' "$@" >expected-targets
capture version --version
capture short-version -v
capture upper-version -V
capture targets --list-targets
capture general --help
capture short-help -h
capture help-word help
capture empty
capture unknown --unknown
capture unknown-short -z
capture bad-version --version extra
capture bad-targets --list-targets extra
capture bad-topic help bogus
capture extra-topic help run extra
for command in build check run index analyze bundle test; do
    capture "$command-topic" help "$command"
    capture "$command-long" "$command" --help
    capture "$command-short" "$command" -h
    capture "$command-invalid" "$command" --unknown
done

fixture="$root/bootstrap/fixtures/projects/cliOptions"
cp "$fixture/cliOptions.test.moi" .
library=$(cd "$root/bootstrap/library" && (pwd -W 2>/dev/null || pwd -P))
grep -v '^library.paths' "$fixture/moislang.properties" >moislang.properties
printf 'library.paths = %s\n' "$library" >>moislang.properties
printf 'package example\nfunc main(): int { return true }\n' >Bad.moi
capture compile-error check Bad.moi
cp Bad.moi broken.test.moi
cp "$root/bootstrap/fixtures/TestCommandProbe.moi" alpha.test.moi
cp alpha.test.moi zeta.test.moi
printf 'zeta.test.moi\r\nalpha.test.moi\r\n' >tests.list
capture tests-json test --filter exact --report json --coverage
capture tests-list test --list
capture tests-junit test alpha.test.moi --report junit
capture tests-mixed test --coverage --list
capture tests-failed test alpha.test.moi --report console
capture tests-unmatched test alpha.test.moi --filter ex
capture tests-compile test broken.test.moi --report json
capture tests-usage test --filter
capture tests-format test --report xml
capture tests-duplicate test --filter one --filter two
printf 'alpha.test.moi\nalpha.test.moi\n' >tests.list
capture tests-invalid test
printf '../alpha.test.moi\n' >tests.list
capture tests-parent test

run_suite() {
    result=0
    "$@" --version -v -V --help -h --list-targets "$version" || result=$?
    if [ "$result" -ne 42 ]; then
        echo "CLI TestRunner failed ($result)" >&2
        exit 1
    fi
}
run_suite "$cli" run cliOptions.test.moi
"$cli" build cliOptions.test.moi -o 'Olá mundo.mlbc'
run_suite "$cli" 'Olá mundo.mlbc' run
echo "CLI TestRunner passed for moil $version (source and bytecode)"
