#!/bin/sh
set -eu

predecessor=${1:?pass a compiler built from an authorized Git checkout}
outputDir=${2:-build/bootstrap/analysis-type-at}

make bootstrap-root-project BUILD_DIR="$outputDir"
cp bootstrap/fixtures/AnalysisTypeAtCapture.moi "$outputDir/root-project/Main.moi"
"$predecessor" build --project "$outputDir/root-project" -o "$outputDir/program"
status=0
"$outputDir/program" || status=$?
test "$status" -eq 42
echo "analysis type-at ok: known expressions, incomplete receiver, shadowing, forward binding, scope, duplicate struct and comment"
