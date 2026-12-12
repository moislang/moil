#!/bin/sh
set -eu

predecessor=${1:?pass a compiler built from an authorized Git checkout}
buildDir=${2:-build/bootstrap/project-source-bindings}

make bootstrap-root-project BUILD_DIR="$buildDir"
cp bootstrap/fixtures/ProjectSourceBindings.moi "$buildDir/root-project/Main.moi"
"$predecessor" build --project "$buildDir/root-project" -o "$buildDir/project-source-bindings"
status=0
MOIS_MODULE_MANIFEST=bootstrap/fixtures/ProjectSourceBindings.list "$buildDir/project-source-bindings" || status=$?
test "$status" -eq 42
echo "project source bindings ok"
