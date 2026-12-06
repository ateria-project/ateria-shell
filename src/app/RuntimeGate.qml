import QtQuick
import Quickshell
import Quickshell.Io

// Quickshell reads the EGL vendor list and allocator settings when the process
// starts, so a direct launch may need one re-exec through tools/ateria-runtime.
// This object owns that check and exposes a single `ready` state to the entry
// point.
QtObject {
    id: root

    readonly property int relaunchStatus: 10
    readonly property int checkTimeoutMs: 5000
    readonly property string helperPath: Quickshell.shellPath("tools/ateria-runtime")

    property bool ready: false
    property bool relaunching: false
    property bool _checkStarted: false
    property bool _settled: false

    Component.onCompleted: check.exec([root.helperPath, "check"])

    function finish(): void {
        if (root.relaunching || root._settled)
            return;
        root._settled = true;
        root.ready = true;
    }

    property Timer watchdog: Timer {
        interval: root.checkTimeoutMs
        repeat: false
        running: !root.ready && !root.relaunching
        onTriggered: {
            console.warn("RuntimeGate: runtime check timed out; starting untuned");
            root.finish();
        }
    }

    property Process check: Process {
        onStarted: root._checkStarted = true

        onExited: (exitCode, exitStatus) => {
            if (root.relaunching || root._settled)
                return;

            if (exitCode !== root.relaunchStatus) {
                root.finish();
                return;
            }

            root.relaunching = true;
            Quickshell.execDetached([root.helperPath, "relaunch"]);
            Qt.quit();
        }

        // If the helper cannot even start, do not leave the shell blank.
        onRunningChanged: {
            if (!running && !root._checkStarted && !root.ready && !root.relaunching)
                root.finish();
        }
    }
}
