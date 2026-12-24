#!/bin/sh
# Exercise the streamed installer without writing to the user's installation.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir mocks
export MOIL_INSTALL_DIR="$tmp/custom bin" PATH="$tmp/mocks:$PATH"
unset MOIL_VERSION
cat > mocks/uname <<'EOF'
#!/bin/sh
case "$1" in -s) echo Darwin ;; -m) echo arm64 ;; esac
EOF
cat > mocks/curl <<'EOF'
#!/bin/sh
set -eu
echo "$2" >> requests
case "$2" in
    https://api.github.com/repos/moislang/moil/releases\?per_page=100) cp releases.json "$4" ;;
    https://github.com/moislang/moil/releases/download/v0.1.0-preview.8/"$archive"*) cp "${2##*/}" "$4" ;;
    *) exit 22 ;;
esac
EOF
chmod +x mocks/*
export archive=moil-0.1.0-preview.8-darwin-aarch64.tar.gz
printf 'working server\n' > moil
tar -czf "$archive" moil
if command -v sha256sum >/dev/null; then sha256sum "$archive"; else shasum -a 256 "$archive"; fi > "$archive.sha256"
cat > releases.json <<EOF
[
  {"tag_name":"v0.1.0-preview.9","draft":false,"assets":[{"name":"moil-0.1.0-preview.9-x86_64.msi","state":"uploaded"}]},
  {"tag_name":"v3.0.0","draft":true,"assets":[{"name":"moil-3.0.0-darwin-aarch64.tar.gz","state":"uploaded"},{"name":"moil-3.0.0-darwin-aarch64.tar.gz.sha256","state":"uploaded"}]},
  {"tag_name":"v2.0.0","draft":false,"assets":[{"name":"moil-2.0.0-darwin-aarch64.tar.gz","state":"uploaded"},{"name":"moil-2.0.0-darwin-aarch64.tar.gz.sha256","state":"starter"}]},
  {"assets":[{"name":"$archive.sha256","state":"uploaded"},{"state":"uploaded","name":"$archive"}],"tag_name":"v0.1.0-preview.8","draft":false}
]
EOF
tr -d '\n' < releases.json > compact
cp compact releases.json
sh < "$root/scripts/install.sh"
cmp moil "$MOIL_INSTALL_DIR/moil"
test "$(wc -l < requests)" -eq 3
: > requests
if MOIL_VERSION=v0.1.0-preview.9 sh < "$root/scripts/install.sh"; then exit 1; fi
test "$(wc -l < requests)" -eq 1
grep -q '/v0.1.0-preview.9/moil-0.1.0-preview.9-darwin-aarch64.tar.gz$' requests
echo '[]' > releases.json
if sh < "$root/scripts/install.sh"; then exit 1; fi
echo invalid > "$archive.sha256"
if MOIL_VERSION=0.1.0-preview.8 sh < "$root/scripts/install.sh"; then exit 1; fi
cmp moil "$MOIL_INSTALL_DIR/moil"
echo 'PASS release selection, exact pin and checksum failure'
