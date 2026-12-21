#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
failed=0

check_no_import() {
    pattern=$1
    message=$2
    shift 2
    matches=$(grep -rn "$pattern" "$@" 2>/dev/null || true)
    if [ -n "$matches" ]; then
        printf '%s\n%s\n' "$matches" "$message" >&2
        failed=1
    fi
}

# Services and core must never depend on UI features or the design system.
check_no_import '^import qs\.src\.features' \
    "core/services must not import features" \
    "$root/src/core" "$root/src/services"
check_no_import '^import qs\.src\.design' \
    "core/services must not import the design system" \
    "$root/src/core" "$root/src/services"

# Feature code must not import styled Qt Quick Controls. Base templates are
# allowed through QtQuick.Templates.
check_no_import '^import QtQuick\.Controls' \
    "features must use the design system, not QtQuick.Controls" \
    "$root/src/features"

exit "$failed"
