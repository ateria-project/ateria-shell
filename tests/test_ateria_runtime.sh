#!/bin/sh
# Tests the runtime-environment preflight used by shell.qml.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
helper="$root/tools/ateria-runtime"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT INT TERM

passed=0
failed=0

check() {
    description=$1
    actual=$2
    expected=$3
    if [ "$actual" = "$expected" ]; then
        printf 'ok - %s\n' "$description"
        passed=$((passed + 1))
    else
        printf 'not ok - %s\n  expected: %s\n  actual:   %s\n' \
            "$description" "$expected" "$actual"
        failed=$((failed + 1))
    fi
}

run_check() {
    if env -i PATH="$PATH" HOME="$tmp/home" \
            ATERIA_DRM_DIR="$tmp/drm" \
            ATERIA_EGL_VENDOR_DIRS="$tmp/vendor" \
            "$@" "$helper" check >/dev/null 2>&1; then
        printf '0\n'
    else
        printf '%s\n' "$?"
    fi
}

mkdir -p "$tmp/home" "$tmp/drm/card0/device" "$tmp/vendor" "$tmp/drivers/amdgpu"
ln -s "$tmp/drivers/amdgpu" "$tmp/drm/card0/device/driver"
printf '1\n' > "$tmp/drm/card0/device/boot_vga"
: > "$tmp/vendor/50_mesa.json"
: > "$tmp/vendor/10_nvidia.json"

check "hybrid systems request a tuned re-exec" "$(run_check)" "10"
check "an already tuned environment is accepted" \
    "$(run_check ATERIA_RUNTIME_TUNED=1)" "0"
check "an explicit EGL vendor is accepted" \
    "$(run_check __EGL_VENDOR_LIBRARY_FILENAMES=/custom/mesa.json MALLOC_CONF=custom)" "0"
check "disabled tuning is accepted" "$(run_check ATERIA_EGL_VENDOR=none)" "0"

rm -f "$tmp/vendor/10_nvidia.json"
check "single-vendor systems do not restart" "$(run_check)" "0"

if "$helper" unknown >/dev/null 2>&1; then
    status=0
else
    status=$?
fi
check "invalid subcommands fail" "$status" "2"

printf '\n%d passed, %d failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
