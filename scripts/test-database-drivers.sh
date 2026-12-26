#!/usr/bin/env bash
# Pass an installed mpkg client on PATH. All publication stays in a temporary directory.
set -euo pipefail
compiler=$(command -v "${1:-moil}")
if [[ "$compiler" != /* ]]; then compiler="$PWD/$compiler"; fi
root=$PWD/bootstrap/fixtures/projects
export MOIL_LIBRARY_ROOT="$PWD/bootstrap/library"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export MOIL_REGISTRY="$tmp/registry"
mkdir "$tmp/registry" "$tmp/provider" "$tmp/app"
cp "$root/driverMocks/"*.moi "$tmp/provider/"
cp "$root/databaseDrivers/Main.moi" "$tmp/app/"
cd "$tmp/provider"
mpkg publish demo.drivers 1.0.0 Probe.moi MockConnection.moi FullDriver.moi LimitedDriver.moi
cd "$tmp/app"
printf 'root.package = demo.client\n' > moislang.properties
mpkg add demo.drivers '^1.0.0'
grep -q '^demo.drivers 1.0.0 ' mod.lock
unset MOIL_REGISTRY
status=0
"$compiler" run Main.moi || status=$?
test "$status" = 42
echo 'Offline database driver consumer passed'
