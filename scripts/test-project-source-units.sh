#!/bin/sh
set -eu

predecessor=${1:?pass a compiler built from the pinned Git predecessor revision}
buildDir=${2:-build/bootstrap/project-source-units}

make bootstrap-root-project BUILD_DIR="$buildDir"
cp bootstrap/fixtures/ProjectSourceUnits.moi "$buildDir/root-project/Main.moi"
"$predecessor" build --project "$buildDir/root-project" -o "$buildDir/project-source-units"
status=0
"$buildDir/project-source-units" || status=$?
test "$status" -eq 42
echo "project source units ok"
