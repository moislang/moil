#!/bin/sh
set -eu

repo="moislang/moil"
api="https://api.github.com/repos/$repo/releases?per_page=100"
version="${MOIL_VERSION:-}"
install_dir="${MOIL_INSTALL_DIR:-$HOME/.local/bin}"

os=$(uname -s)
arch=$(uname -m)
case "$os:$arch" in
    Linux:x86_64|Linux:amd64) platform=linux-x86_64 ;;
    Darwin:x86_64|Darwin:amd64) platform=darwin-x86_64 ;;
    Darwin:arm64|Darwin:aarch64) platform=darwin-aarch64 ;;
    *)
        echo "No Moil CLI package for $os/$arch. Available: Linux x86_64 and macOS x86_64/ARM64." >&2
        exit 1
        ;;
esac

tmp_dir=$(mktemp -d)
stage=
trap 'rm -rf "$tmp_dir"; if [ -n "$stage" ]; then rm -rf "$stage"; fi' EXIT HUP INT TERM
pattern='^(0|[1-9][0-9]*)[.](0|[1-9][0-9]*)[.](0|[1-9][0-9]*)(-[0-9A-Za-z.-]+)?$'
if [ -z "$version" ]; then
    # The MSI can be published before the CLI archives. Keep each pair
    # scoped to one release. Tokenize strings intact, including release notes
    # with escaped quotes, so compact and pretty GitHub responses both work.
    curl -fsSL "$api" -o "$tmp_dir/releases.json"
    version=$(LC_ALL=C awk -v platform="$platform" -v pattern="$pattern" '
        function finish(    version, file) {
            version = substr(tag, 2)
            file = "moil-" version "-" platform ".tar.gz"
            if (published && substr(tag, 1, 1) == "v" && version ~ pattern &&
                (file in uploaded) && ((file ".sha256") in uploaded)) {
                print version
                exit
            }
            for (file in uploaded) delete uploaded[file]
            published = 0
            tag = ""
        }
        {
            while (match($0, /"([^"\\]|\\.)*"|[][{}:]|true|false|null|[0-9]+/)) {
                token = substr($0, RSTART, RLENGTH)
                $0 = substr($0, RSTART + RLENGTH)
                if (token == ":") { key = last; continue }
                if (token == "[" || token == "{") {
                    depth++
                    if (depth == 3) assets = (key == "\"assets\"")
                    if (depth == 4) name = state = ""
                } else if (token == "]" || token == "}") {
                    if (depth == 4 && assets && state == "uploaded") uploaded[name] = 1
                    if (depth == 2) finish()
                    depth--
                } else {
                    value = substr(token, 2, length(token) - 2)
                    if (depth == 2 && key == "\"tag_name\"") tag = value
                    if (depth == 2 && key == "\"draft\"") published = (token == "false")
                    if (depth == 4 && key == "\"name\"") name = value
                    if (depth == 4 && key == "\"state\"") state = value
                }
                last = token
                key = ""
            }
        }' "$tmp_dir/releases.json")
    if [ -z "$version" ]; then
        echo "No published Moil archive and checksum for $platform." >&2
        exit 1
    fi
else
    version=${version#v}
    if ! printf '%s' "$version" | grep -Eq "$pattern"; then
        echo "Invalid Moil version: $version" >&2
        exit 1
    fi
fi

archive="moil-$version-$platform.tar.gz"
base="https://github.com/$repo/releases/download/v$version/$archive"
curl -fsSL "$base" -o "$tmp_dir/$archive"
curl -fsSL "$base.sha256" -o "$tmp_dir/$archive.sha256"
expected=$(awk '{print $1}' "$tmp_dir/$archive.sha256")
if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum "$tmp_dir/$archive" | awk '{print $1}')
else
    actual=$(shasum -a 256 "$tmp_dir/$archive" | awk '{print $1}')
fi
if [ "$actual" != "$expected" ]; then
    echo "Checksum verification failed for $archive" >&2
    exit 1
fi

mkdir -p "$tmp_dir/extracted" "$install_dir"
tar -xzf "$tmp_dir/$archive" -C "$tmp_dir/extracted"
stage=$(mktemp -d "$install_dir/.moil-install.XXXXXXXX")
install "$tmp_dir/extracted/moil" "$stage/moil"
# Older releases shipped a standalone executable. For new releases publish
# the complete version directory before switching the active launcher.
if [ -d "$tmp_dir/extracted/moil-dist" ]; then
    payload="$tmp_dir/extracted/moil-dist/$version"
    target="$install_dir/moil-dist/$version"
    if [ ! -x "$payload/moil-core" ] || [ ! -f "$payload/manifest.json" ] ||
            [ ! -f "$payload/library/moislang.properties" ]; then
        echo "Incomplete compiler distribution for $version" >&2
        exit 1
    fi
    mkdir -p "$install_dir/moil-dist"
    if [ -e "$target" ]; then
        diff -r "$payload" "$target" >/dev/null || {
            echo "Conflicting compiler distribution at $target" >&2
            exit 1
        }
    else
        cp -R "$payload" "$stage/payload"
        mv "$stage/payload" "$target"
    fi
fi
mv -f "$stage/moil" "$install_dir/moil"
echo "Installed Moil $version at $install_dir/moil"
case ":$PATH:" in
    *":$install_dir:"*) ;;
    *) echo "Add $install_dir to PATH if it is not already configured." ;;
esac
echo "Run: $install_dir/moil --help"
