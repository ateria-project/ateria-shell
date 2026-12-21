#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
shader_dir="$root/src/features/wallpaper/shaders"

qsb=${QSB:-}
if [ -z "$qsb" ]; then
    if [ -x /usr/lib/qt6/bin/qsb ]; then
        qsb=/usr/lib/qt6/bin/qsb
    else
        qsb=qsb
    fi
fi

if ! command -v "$qsb" >/dev/null 2>&1 && [ ! -x "$qsb" ]; then
    printf 'build-shaders: qsb tool not found (%s)\n' "$qsb" >&2
    exit 1
fi

qsb_qt6=0
if "$qsb" --help 2>&1 | grep -q -- '--qt6'; then
    qsb_qt6=1
fi

status=0
for fragment in "$shader_dir"/*.frag; do
    [ -e "$fragment" ] || continue
    set -- -o "$fragment.qsb" "$fragment"
    [ "$qsb_qt6" -eq 0 ] || set -- --qt6 "$@"
    if ! "$qsb" "$@"; then
        printf 'Could not compile %s\n' "$fragment" >&2
        status=1
    fi
done
exit "$status"
