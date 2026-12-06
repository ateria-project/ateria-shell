//@ pragma CacheDir $BASE/ateria

import QtQuick
import Quickshell
import qs.src.app

// Entry point. RuntimeGate asks the helper whether this process should re-exec
// for a tuned EGL/allocator environment before any shell windows are created.
ShellRoot {
    id: root

    RuntimeGate {
        id: runtime
    }

    Variants {
        model: runtime.ready ? [true] : []

        App {}
    }
}
