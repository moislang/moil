#!/bin/sh
# Project resolution gate (SPEC-0003).
#
#   scripts/test-projects.sh portable <compiler> <build-dir>
#     Checks that give the same result on every host. Run with the SnBC
#     compiler bundle, which has no directory listing (HostShim.moi): type
#     imports, libraries, qualified entries and every pre-listing diagnostic,
#     plus MOISL6010 for a package import.
#   scripts/test-projects.sh listing <compiler> <build-dir>
#     Checks that need the host listing (RUNTIME_CALL 9): `index`, package
#     imports and listing diagnostics. Run with the native compiler on a host
#     whose runtime lists folders (Linux AArch64).
set -u
mode=$1
compiler=$2
out=$3/projects
projects=bootstrap/fixtures/projects
invalid=$projects/invalid
mkdir -p "$out"
failures=0

# expect <name> <status> <expected first line or -> <command...>
expect() {
    name=$1
    status=$2
    line=$3
    shift 3
    "$@" > "$out/$name.txt" 2>&1
    actual=$?
    if [ "$actual" -ne "$status" ]; then
        echo "$name: exit $actual, expected $status"
        tr -d '\r' < "$out/$name.txt"
        failures=$((failures + 1))
        return
    fi
    if [ "$line" != "-" ] && ! tr -d '\r' < "$out/$name.txt" | grep -Fqx -- "$line"; then
        echo "$name: missing line: $line"
        tr -d '\r' < "$out/$name.txt"
        failures=$((failures + 1))
    fi
}

if [ "$mode" = portable ]; then
    expect regex-import 0 "MOI-42 matches true" "$compiler" run "$projects/regex/Main.moi"
    # Exercise >80k tokens in one imported file without a deeply nested
    # expression. The bundled bootstrap used to overflow during rebasing.
    largeDir="$out/large"
    mkdir -p "$largeDir/model"
    awk 'BEGIN {
        print "package demo.model"
        for (i = 0; i < 128; i++) {
            print "func value" i "(): int { var x = 0"
            for (j = 0; j < 128; j++) print "x = x + 1"
            print "return x }"
        }
        print "public func Values(): int { return value127() }"
    }' > "$largeDir/model/Values.moi" || exit 1
    printf '%s\n' 'package demo' 'import demo.model.Values' 'func main(): int { return Values() - 86 }' > "$largeDir/Main.moi"
    expect large-import 42 - "$compiler" run "$largeDir/Main.moi"

    headerDir="$out/headers"
    mkdir -p "$headerDir/model"
    printf '%s\n' 'package demo.model;' 'public class User { private id: string }' > "$headerDir/model/User.moi"
    printf '%s\n' 'package demo;' 'import demo.model.User;' 'func main(): int { let user = User(); return 42 }' > "$headerDir/Main.moi"
    expect header-semicolons 42 - "$compiler" run "$headerDir/Main.moi"
    printf '%s\n' 'package demo' 'import demo.model.' 'func main() {}' > "$headerDir/Bad.moi"
    expect malformed-import 1 " --> $headerDir/Bad.moi:2:8" "$compiler" run "$headerDir/Bad.moi"
    printf '%s\n' 'package demo' 'func main() {' '    let user = User()' '}' > "$headerDir/Missing.moi"
    expect missing-call 1 " --> $headerDir/Missing.moi:3:16" "$compiler" run "$headerDir/Missing.moi"
    if ! grep -Fq 'cannot resolve call to `User`' "$out/missing-call.txt"; then
        echo "missing-call: expected the unresolved callee name"
        failures=$((failures + 1))
    fi
    printf '%s\n' 'package demo' 'func work(x: int): void {}' 'func main() {' '    pulsar work("abc")' '}' > "$headerDir/BadTask.moi"
    expect task-argument 1 " --> $headerDir/BadTask.moi:4:17" "$compiler" run "$headerDir/BadTask.moi"
    if ! grep -Fq 'error[MOISL4007]' "$out/task-argument.txt"; then
        echo "task-argument: expected a type error before launch"
        failures=$((failures + 1))
    fi
    functions="$out/functions"
    mkdir -p "$functions/math"
    printf '%s\n' 'package demo.math' 'private func hidden(): int { return 42 }' \
        'public func identity<T>(value: T): T { return value }' \
        'func sibling(): int { return hidden() }' > "$functions/math/Operations.moi"
    printf '%s\n' "$functions/math/Operations.moi" > "$functions/modules.list"
    printf '%s\n' 'package demo' 'import demo.math.identity' 'func main(): int { return identity(42) }' > "$functions/Main.moi"
    expect named-generic 42 - env MOIS_MODULE_MANIFEST="$functions/modules.list" "$compiler" run "$functions/Main.moi"
    printf '%s\n' 'package demo' 'import demo.math' 'func main(): int { return identity(42) }' > "$functions/Main.moi"
    expect package-no-functions 1 " --> $functions/Main.moi:3:27" env MOIS_MODULE_MANIFEST="$functions/modules.list" "$compiler" run "$functions/Main.moi"
    printf '%s\n' 'package demo' 'import demo.math.identity' 'func main(): int { return sibling() }' > "$functions/Main.moi"
    expect function-no-siblings 1 " --> $functions/Main.moi:3:27" env MOIS_MODULE_MANIFEST="$functions/modules.list" "$compiler" run "$functions/Main.moi"
    for name in hidden absent; do
        printf '%s\n' 'package demo' "import demo.math.$name" 'func main(): int { return 0 }' > "$functions/Main.moi"
        expect "function-$name" 1 " --> $functions/Main.moi:2:8" env MOIS_MODULE_MANIFEST="$functions/modules.list" "$compiler" run "$functions/Main.moi"
    done
    printf '%s\n' 'package demo' 'import mois.compiler.codegen.stackOp' 'func main(): int { return 0 }' > "$functions/Main.moi"
    expect compiler-function 1 " --> $functions/Main.moi:2:8" env MOIS_MODULE_MANIFEST="$functions/modules.list" "$compiler" run "$functions/Main.moi"
    if ! grep -Fq MOISL4028 "$out/compiler-function.txt"; then
        echo "compiler-function: expected an internal import diagnostic"
        failures=$((failures + 1))
    fi
    homonyms_manifest=$projects/homonyms/modules.list
    expect homonyms-index 0 "export demo.left.Item $projects/homonyms/left/Item.moi" \
        env MOIS_MODULE_MANIFEST=$homonyms_manifest "$compiler" index $projects/homonyms/Main.moi
    if ! tr -d '\r' < "$out/homonyms-index.txt" | grep -Fqx "export demo.right.Item $projects/homonyms/right/Item.moi"; then
        echo "homonyms-index: missing second qualified export"
        failures=$((failures + 1))
    fi
    expect homonyms-reversed 0 - env MOIS_MODULE_MANIFEST=$homonyms_manifest "$compiler" index $projects/homonyms/MainReverse.moi
    if ! cmp -s "$out/homonyms-index.txt" "$out/homonyms-reversed.txt"; then
        echo "homonyms: export identities depend on import order"
        failures=$((failures + 1))
    fi
    expect homonyms-duplicate 1 "error[MOISL6018]: duplicate qualified type declaration at line 6, span 41..49 in $projects/homonyms/Duplicate.moi" \
        "$compiler" index $projects/homonyms/Duplicate.moi
    expect homonyms-keyword-import 0 "export demo.class.Item $projects/homonyms/class/Item.moi" \
        "$compiler" index $projects/homonyms/MainKeyword.moi
    expect homonyms-build 0 - env MOIS_MODULE_MANIFEST=$homonyms_manifest "$compiler" build $projects/homonyms/Main.moi -o "$out/homonyms.mlbc"
    expect homonyms-run 42 - "$compiler" "$out/homonyms.mlbc" run
    expect homonyms-ambiguous 1 "note: source span 88..93 in $projects/homonyms/AmbiguousMain.moi" \
        env MOIS_MODULE_MANIFEST=$homonyms_manifest "$compiler" build $projects/homonyms/AmbiguousMain.moi -o "$out/ambiguous.mlbc"
    if ! grep -Fq 'MOISL4021' "$out/homonyms-ambiguous.txt"; then
        echo "homonyms-ambiguous: missing ambiguity diagnostic"
        failures=$((failures + 1))
    fi
    expect app-run 42 "project app ok" "$compiler" run $projects/app/App.moi
    expect app-build 0 - "$compiler" build $projects/app/App.moi -o "$out/app.mlbc"
    expect app-image 42 "project app ok" "$compiler" "$out/app.mlbc" run
    here=$(pwd)
    case "$compiler" in /*|?:/*) absolute=$compiler ;; *) absolute=$here/$compiler ;; esac
    (cd $projects/app && "$absolute" run com.example.App) > "$out/app-qualified.txt" 2>&1
    status=$?
    if [ "$status" -ne 42 ]; then echo "app-qualified: exit $status, expected 42"; failures=$((failures + 1)); fi
    expect tool-no-listing 1 "error[MOISL6010]: cannot expand package import \`com.example.services\`: directory listing is not available on this host at line 4, span 90..110 in $projects/app/tools/Tool.moi" \
        "$compiler" run $projects/app/tools/Tool.moi
    if ! tr -d '\r' < "$out/tool-no-listing.txt" | grep -Fqx "hint: check the .moi file path and case, or set MOIS_MODULE_MANIFEST for package imports"; then
        echo "tool-no-listing: missing actionable hint"
        failures=$((failures + 1))
    fi
    expect tool-manifest 41 "hello from services" env MOIS_MODULE_MANIFEST=$projects/app/modules.list \
        "$compiler" run $projects/app/tools/Tool.moi first
    expect root-flag-mismatch 1 "error[MOISL6015]: --root-package does not match root.package in moislang.properties in $projects/app/moislang.properties" \
        "$compiler" run $projects/app/App.moi --root-package com.other
    expect root-flag-invalid 1 "error[MOISL6014]: invalid package name" \
        "$compiler" run $projects/app/App.moi --root-package 9bad
    expect malformed-line 1 "error[MOISL6001]: malformed property line at line 2, span 18..27 in $invalid/malformed-line/moislang.properties" \
        "$compiler" build $invalid/malformed-line/Main.moi -o "$out/x.mlbc"
    expect unknown-key 1 "error[MOISL6002]: unknown property key at line 2, span 14..25 in $invalid/unknown-key/moislang.properties" \
        "$compiler" build $invalid/unknown-key/Main.moi -o "$out/x.mlbc"
    expect duplicate-key 1 "error[MOISL6003]: duplicate property key at line 2, span 18..30 in $invalid/duplicate-key/moislang.properties" \
        "$compiler" build $invalid/duplicate-key/Main.moi -o "$out/x.mlbc"
    expect entry-not-found 1 "error[MOISL6004]: entry not found in $invalid/none/Main.moi" \
        "$compiler" run $invalid/none/Main.moi
    expect no-package 1 "error[MOISL6005]: entry file has no package declaration at line 1, span 0..0 in $invalid/no-package/Main.moi" \
        "$compiler" build $invalid/no-package/Main.moi -o "$out/x.mlbc"
    expect outside-root 1 "error[MOISL6006]: entry package is not under the root package at line 1, span 8..17 in $invalid/outside-root/Main.moi" \
        "$compiler" build $invalid/outside-root/Main.moi -o "$out/x.mlbc"
    expect folder-mismatch 1 "error[MOISL6007]: entry folders do not match its package segments at line 1, span 8..18 in $invalid/folder-mismatch/sub/Main.moi" \
        "$compiler" build $invalid/folder-mismatch/sub/Main.moi -o "$out/x.mlbc"
    expect package-mismatch 1 "error[MOISL6008]: file package does not match its folder at line 1, span 8..18 in $invalid/package-mismatch/models/Thing.moi" \
        "$compiler" build $invalid/package-mismatch/Main.moi -o "$out/x.mlbc"
    expect unresolved-import 1 "error[MOISL6009]: cannot resolve import \`org.nowhere.Thing\` at line 3, span 21..38 in $invalid/unresolved-import/Main.moi" \
        "$compiler" build $invalid/unresolved-import/Main.moi -o "$out/x.mlbc"
    if ! tr -d '\r' < "$out/unresolved-import.txt" | grep -Fqx "hint: check the import spelling, root.package, source.dir and library.paths in moislang.properties"; then
        echo "unresolved-import: missing actionable hint"
        failures=$((failures + 1))
    fi
    expect missing-library 1 "error[MOISL6011]: project folder has no moislang.properties with root.package in $invalid/missing-library/missing-library" \
        "$compiler" build $invalid/missing-library/Main.moi -o "$out/x.mlbc"
    expect library-collision 1 "error[MOISL6012]: library root package is already the root of another project in $invalid/library-collision/self" \
        "$compiler" build $invalid/library-collision/Main.moi -o "$out/x.mlbc"
    expect main-outside-entry 1 "error[MOISL6013]: main is declared outside the entry file at line 3, span 14..18 in $invalid/main-outside-entry/Helper.moi" \
        "$compiler" build $invalid/main-outside-entry/Main.moi -o "$out/x.mlbc"
    expect compile-error 1 "note: unit line 6 is line 6 of $invalid/compile-error/Broken.moi" \
        "$compiler" build $invalid/compile-error/Main.moi -o "$out/x.mlbc"
    expect compile-error-entry 1 "note: source span 74..75 in $invalid/compile-error-entry/Main.moi" \
        "$compiler" build $invalid/compile-error-entry/Main.moi -o "$out/x.mlbc"
    expect untyped-result 1 - "$compiler" build $invalid/untyped-result/Main.moi -o "$out/x.mlbc"
    if ! grep -Fq 'MOISL4016' "$out/untyped-result.txt"; then
        echo "untyped-result: expected the Error trait bound diagnostic"
        failures=$((failures + 1))
    fi
    expect usage 2 - "$compiler" build
elif [ "$mode" = listing ]; then
    expect app-index 0 - "$compiler" index $projects/app
    if ! tr -d '\r' < "$out/app-index.txt" | cmp -s - $projects/expected/app.index; then
        echo "app-index: output differs from $projects/expected/app.index"
        tr -d '\r' < "$out/app-index.txt"
        failures=$((failures + 1))
    fi
    expect tool-run 42 "hello from services" "$compiler" run $projects/app/tools/Tool.moi first second
    expect tool-build 0 - "$compiler" build $projects/app/tools/Tool.moi -o "$out/tool.mlbc"
    expect tool-image 41 "hello from services" "$compiler" "$out/tool.mlbc" run first
    expect index-package-mismatch 1 "error[MOISL6008]: file package does not match its folder at line 1, span 8..18 in $invalid/package-mismatch/models/Thing.moi" \
        "$compiler" index $invalid/package-mismatch
    expect index-missing-source 1 "error[MOISL6016]: source folder cannot be listed in $invalid/missing-source/nowhere" \
        "$compiler" index $invalid/missing-source
else
    echo "usage: scripts/test-projects.sh portable|listing <compiler> <build-dir>"
    exit 2
fi

if [ "$failures" -ne 0 ]; then
    echo "project gate ($mode): $failures failure(s)"
    exit 1
fi
echo "project gate ($mode) ok"
