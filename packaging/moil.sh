#!/bin/sh
# Relocatable bootstrap CLI. Keep the caller's working directory and arguments.
set -eu
bin=$(CDPATH= cd -P "$(dirname "$0")" && pwd)
home="$bin/moil-dist/@VERSION@"
export MOIL_LIBRARY_ROOT="${MOIL_LIBRARY_ROOT:-$home/library}"
exec "$home/moil-core" "$@"
