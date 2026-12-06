#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
failed=0

fail() {
    printf '%s\n' "$1" >&2
    failed=1
}

# Services and core must never depend on UI features.
if grep -rn '^import qs\.src\.features' "$root/src/core" "$root/src/services" >/dev/null 2>&1; then
    grep -rn '^import qs\.src\.features' "$root/src/core" "$root/src/services" >&2
    fail "core/services must not import features"
fi

# Services and core must not depend on the design system.
if grep -rn '^import qs\.src\.design' "$root/src/core" "$root/src/services" >/dev/null 2>&1; then
    grep -rn '^import qs\.src\.design' "$root/src/core" "$root/src/services" >&2
    fail "core/services must not import the design system"
fi

# Feature code must not import styled Qt Quick Controls. Base templates are
# allowed through QtQuick.Templates.
if grep -rn '^import QtQuick\.Controls' "$root/src/features" >/dev/null 2>&1; then
    grep -rn '^import QtQuick\.Controls' "$root/src/features" >&2
    fail "features must use the design system, not QtQuick.Controls"
fi

exit "$failed"
