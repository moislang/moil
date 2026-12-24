#!/bin/sh
set -eu

predecessor=$1
outputDir=$2

make bootstrap-root-project BUILD_DIR="$outputDir"
cp bootstrap/fixtures/AnalysisNamesIdentity.moi "$outputDir/root-project/Main.moi"
"$predecessor" build --project "$outputDir/root-project" -o "$outputDir/analysis-names-identity"
status=0
"$outputDir/analysis-names-identity" || status=$?
test "$status" -eq 42

make bootstrap-root-project BUILD_DIR="$outputDir"
"$predecessor" build --project "$outputDir/root-project" -o "$outputDir/mois-bootstrap"
"$outputDir/mois-bootstrap" analyze bootstrap/fixtures/AnalysisNamesSource.moi --schema-version 4 > "$outputDir/source.json"
python3 scripts/test-analysis-recovery.py --compare bootstrap/fixtures/expected/AnalysisNamesSource.schema4.json "$outputDir/source.json"
python3 scripts/test-analysis-for.py "$outputDir/mois-bootstrap" "$outputDir"
python3 scripts/test-analysis-inference.py "$outputDir/mois-bootstrap"
echo "analysis names ok: local scopes, direct uses and schema 4"
