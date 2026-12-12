#!/bin/sh
set -eu

predecessor=$1
outputDir=$2

make bootstrap-root-project BUILD_DIR="$outputDir"
cp bootstrap/fixtures/AnalysisVisibleAt.moi "$outputDir/root-project/Main.moi"
"$predecessor" build --project "$outputDir/root-project" -o "$outputDir/analysis-visible-at"
status=0
"$outputDir/analysis-visible-at" || status=$?
test "$status" -eq 42

echo "analysis visibleAt ok: scope, shadowing, order and out-of-range offset"
