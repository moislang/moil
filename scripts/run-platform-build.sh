#!/usr/bin/env bash
set -uo pipefail

# The pinned bootstrap compiler still emits its historical SNOVA prefix.
# Keep workflow diagnostics in the current Moislang namespace while preserving
# the original make exit status.
make "$@" 2>&1 | sed 's/SNOVA/MOISL/g'
status=${PIPESTATUS[0]}
exit "$status"
