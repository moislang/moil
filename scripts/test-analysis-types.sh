#!/bin/sh
set -eu

predecessor=${1:?pass a compiler built from an authorized Git checkout}
outputDir=${2:-build/bootstrap/analysis-types}

for fixtureName in AnalysisTypesIdentity AnalysisTypesCapture AnalysisTypesInvalid; do
    fixtureDir="$outputDir/$fixtureName"
    make bootstrap-root-project BUILD_DIR="$fixtureDir"
    cp "bootstrap/fixtures/$fixtureName.moi" "$fixtureDir/root-project/Main.moi"
    "$predecessor" build --project "$fixtureDir/root-project" -o "$fixtureDir/program"
    status=0
    "$fixtureDir/program" || status=$?
    test "$status" -eq 42
done

echo "analysis types ok: signatures, locals, invalid binding and UTF-8 type text"
