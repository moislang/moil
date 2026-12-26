#!/usr/bin/env bash
set -uo pipefail

# The pinned bootstrap compiler still emits its historical diagnostic prefix.
# Keep workflow diagnostics in the current Moislang namespace while preserving
# the original make exit status.
make "$@" 2>&1 | sed -E 's/(error\[)[A-Z]+([0-9]{4}\])/\1MOISL\2/g;s/(warning\[)[A-Z]+([0-9]{4}\])/\1MOISW\2/g'
status=${PIPESTATUS[0]}
exit "$status"
