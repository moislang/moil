#!/bin/sh
set -eu

compiler=$1
predecessor=$2
outputDir=$3
fixture=bootstrap/fixtures/TypedCfgUnaryNegation.moi
invalidFixture=bootstrap/fixtures/TypedCfgUnaryNegationInvalid.moi
mkdir -p "$outputDir"

"$compiler" "$fixture" "$outputDir/unary-negation.mlbc"
"$compiler" "$fixture" "$outputDir/unary-negation.s" native > "$outputDir/native-build.log"
as -arch arm64 "$outputDir/unary-negation.s" -o "$outputDir/unary-negation.o"
sdkVersion=$(xcrun --show-sdk-version)
sdkPath=$(xcrun --show-sdk-path)
ld -arch arm64 -platform_version macos "$sdkVersion" "$sdkVersion" -syslibroot "$sdkPath" -lSystem -e _main "$outputDir/unary-negation.o" -o "$outputDir/unary-negation.native"

vmExit=0
"$compiler" "$outputDir/unary-negation.mlbc" run > "$outputDir/vm.txt" || vmExit=$?
referenceExit=0
"$predecessor" run-mlbc "$outputDir/unary-negation.mlbc" > "$outputDir/reference.txt" || referenceExit=$?
nativeExit=0
"$outputDir/unary-negation.native" > "$outputDir/native.txt" || nativeExit=$?
test "$vmExit" -eq 42
test "$referenceExit" -eq "$vmExit"
test "$nativeExit" -eq "$vmExit"
cmp "$outputDir/vm.txt" "$outputDir/reference.txt"
cmp "$outputDir/vm.txt" "$outputDir/native.txt"

if "$compiler" "$invalidFixture" "$outputDir/invalid.mlbc" > "$outputDir/invalid.txt"; then
    echo "expected unary type error" >&2
    exit 1
fi
grep -Fqx 'error[MOISL4009]: invalid operand type for unary operator at line 6, span 97..98' "$outputDir/invalid.txt"
echo "typed CFG unary negation ok: VM, reference and native exit 42; invalid operand rejected"
