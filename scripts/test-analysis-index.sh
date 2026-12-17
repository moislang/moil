#!/bin/sh
set -eu

predecessor=$1
outputDir=$2

make bootstrap-root-project BUILD_DIR="$outputDir"
sed -E -f bootstrap/seed/compat/imports.sed bootstrap/fixtures/AnalysisIndex.moi > "$outputDir/root-project/Main.moi"
"$predecessor" build --project "$outputDir/root-project" -o "$outputDir/analysis-index"
status=0
"$outputDir/analysis-index" || status=$?
test "$status" -eq 42
echo "analysis index ok: UTF-8 byte lines, token offsets and boundaries"
