#!/usr/bin/env bash
# Use the compiler built from this checkout. Native fixtures require Linux x64.
set -euo pipefail
compiler=${1:-moil}
export MOIL_LIBRARY_ROOT="$PWD/bootstrap/library"
root=bootstrap/fixtures/projects
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/build"
expect42() {
    local status=0
    "$@" || status=$?
    if [[ "$status" != 42 ]]; then echo "Expected 42, got $status for $*" >&2; exit 1; fi
}
export EDITION=en
expect42 "$compiler" run "$root/visibility/Main.moi"
"$compiler" index "$root/visibility/Main.moi" > "$tmp/index"
grep -F "export visibility.Access " "$tmp/index"
if grep -E 'visibility\.(Detail|internalCode)|export samplelib.Helper|export moilang.library.runtime.Runtime' "$tmp/index"; then exit 1; fi
grep -F "export samplelib.PublicApi " "$tmp/index"
export MOIS_MODULE_MANIFEST="$root/visibility/modules.list"
expect42 "$compiler" run "$root/visibility/Package.moi"
for case in Host Import Package Unresolved Method Static Type Function; do
    if "$compiler" check "$root/visibility/Invalid$case.moi" > "$tmp/error" 2>&1; then exit 1; fi
    case "$case" in
        Host|Import) code=6009 ;;
        Method|Static) code=4023 ;;
        *) code=3001 ;;
    esac
    grep -F "error[MOISL$code]" "$tmp/error"
done
unset MOIS_MODULE_MANIFEST
# The standalone backend cannot bypass project visibility with a raw call.
if "$compiler" "$root/visibility/InvalidHost.moi" "$tmp/host.mlbc" > "$tmp/error" 2>&1; then exit 1; fi
grep -F 'error[MOISL3001]' "$tmp/error"
test ! -e "$tmp/host.mlbc"
expect42 "$compiler" run "$root/databaseContracts/Main.moi"
expect42 "$compiler" run "$root/databaseDrivers/Main.moi"
expect42 "$compiler" run "$root/numbers64/Main.moi"
for fixture in primitive64 primitiveWide; do
    expect42 "$compiler" run "$root/$fixture/Main.moi"
    for source in "$root/$fixture"/Invalid*.moi; do
        if "$compiler" check "$source" > "$tmp/error" 2>&1; then
            echo "Expected compiler rejection for $source" >&2
            exit 1
        fi
        case "$source" in
            */InvalidMix.moi|*/InvalidProduct.moi) code=4008 ;;
            *) code=4047 ;;
        esac
        grep -F "error[MOISL$code]" "$tmp/error"
        grep -F "$(basename "$source")" "$tmp/error"
    done
done
if [[ ${2:-} != --linux ]]; then exit 0; fi
for fixture in loopbackPeers checkedIo databaseContracts databaseDrivers numbers64 primitive64 primitiveWide httpsLoopback; do
    "$compiler" build "$root/$fixture/Main.moi" --emit-asm x86_64-unknown-linux-gnu -o "$tmp/$fixture.s"
    as "$tmp/$fixture.s" -o "$tmp/$fixture.o"
    ld -static -e _start "$tmp/$fixture.o" -o "$tmp/$fixture"
done
(
    cd "$tmp"
    for test in loopbackPeers checkedIo databaseContracts databaseDrivers numbers64 primitive64 primitiveWide; do expect42 timeout 20 "./$test"; done
    # Run in a disposable test environment with an isolated trust store.
    # The HTTPS test server is only reachable over the loopback interface.
    openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem -days 1 \
        -subj /CN=localhost -addext subjectAltName=DNS:localhost 2>/dev/null
    node -e '
      const fs = require("node:fs");
      const options = {key: fs.readFileSync("key.pem"), cert: fs.readFileSync("cert.pem")};
      require("node:https").createServer(options, (request, response) => {
        response.writeHead(request.url === "/" ? 200 : 404);
        response.end(request.url === "/" ? "moi" : "missing");
      }).listen(19443, "127.0.0.1", () => fs.writeFileSync("ready", ""));
    ' &
    server=$!
    trap 'kill "$server" 2>/dev/null || true' EXIT
    for i in {1..50}; do [[ -f ready ]] && break; sleep .1; done
    test -f ready
    export CURL_CA_BUNDLE="$PWD/cert.pem"
    expect42 timeout 50 ./httpsLoopback
)
