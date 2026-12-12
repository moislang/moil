#!/bin/sh
set -eu

predecessor=$1
outputDir=$2

for fixtureName in DecimalDivideToScale DecimalDivideByZero; do
    fixtureDir="$outputDir/$fixtureName"
    make bootstrap-root-project BUILD_DIR="$fixtureDir"
    cp "bootstrap/fixtures/$fixtureName.moi" "$fixtureDir/root-project/Main.moi"
    "$predecessor" build --project "$fixtureDir/root-project" -o "$fixtureDir/program"
    status=0
    "$fixtureDir/program" || status=$?
    test "$status" -eq 42
done

echo "decimal divideToScale ok: signed, unsigned and zero-divisor fixtures exit 42"
