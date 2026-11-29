//@ pragma CacheDir $BASE/ateria

import QtQuick
import Quickshell
import Quickshell.Io
import qs.shell

ShellRoot {
    id: root

    // Quickshell reads the EGL and allocator environment when the process
    // starts. Direct launches do not pass through tools/ateria-shell, so ask
    // the runtime helper whether a tuned re-exec is needed before creating any
    // shell windows.
    readonly property int relaunchRequiredStatus: 10
    property bool shellReady: false
    property bool relaunching: false
    property bool runtimeCheckStarted: false

    Component.onCompleted: {
        runtimeCheck.exec([Quickshell.shellPath("tools/ateria-runtime"), "check"]);
    }

    Process {
        id: runtimeCheck

        onStarted: root.runtimeCheckStarted = true

        onExited: (exitCode, exitStatus) => {
            if (root.relaunching)
                return;

            if (exitCode !== root.relaunchRequiredStatus) {
                root.shellReady = true;
                return;
            }

            root.relaunching = true;
            Quickshell.execDetached([Quickshell.shellPath("tools/ateria-runtime"), "relaunch"]);
            Qt.quit();
        }

        // Process does not emit exited() when the helper is missing. Start the
        // shell normally if the check never managed to launch.
        onRunningChanged: {
            if (!running && !root.runtimeCheckStarted && !root.shellReady && !root.relaunching)
                root.shellReady = true;
        }
    }

    Variants {
        model: root.shellReady ? [true] : []

        Shell {}
    }
}
