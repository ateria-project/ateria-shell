#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
export QT_QPA_PLATFORM=${QT_QPA_PLATFORM:-offscreen}
export QML_IMPORT_PATH="$root/.build/native/qml${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"

runner=${QMLTESTRUNNER:-/usr/lib/qt6/bin/qmltestrunner}
if [ ! -x "$runner" ]; then
    runner=qmltestrunner
fi

exec "$runner" -input "$root/tests/unit" "$@"
