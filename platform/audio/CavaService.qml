pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Ateria.Session

/*
 * Spectrogram data for the desktop audio visualizer.
 *
 * Cava performs the PipeWire capture and FFT in its own process. The shell
 * only consumes its raw ASCII output, which keeps the native build free of
 * an optional libcava dependency. The process is reference counted so it
 * runs only while a surface is actually showing the visualizer.
 */
Singleton {
    id: root

    readonly property string configPath: Quickshell.shellPath("assets/cava/ateria.conf")
    readonly property bool available: root._executablePath.length > 0
    readonly property bool running: cavaProcess.running

    // Normalized 0..1 values for one frame.
    property var values: []

    property int activeSurfaces: 0
    property bool _probed: false
    property string _executablePath: ""
    property bool failed: false
    property bool _expectedStop: false
    property bool _silent: true
    property double _lastFrameAt: 0

    function acquire(): void {
        // Start from a clean probe each time the visualizer becomes visible so
        // installing Cava or recovering from a transient failure needs no
        // shell restart. A failure that happens while visible is not retried
        // in a tight loop.
        if (root.activeSurfaces === 0) {
            root._probed = false;
            root.failed = false;
        }

        root.activeSurfaces += 1;
        root.sync();
    }

    function release(): void {
        if (root.activeSurfaces <= 0)
            return;

        root.activeSurfaces -= 1;
        if (root.activeSurfaces === 0) {
            root.values = [];
            root._silent = true;
        }
        root.sync();
    }

    function restart(): void {
        if (root.activeSurfaces <= 0)
            return;

        root.failed = false;
        root._probed = false;
        root._silent = false;
        root._lastFrameAt = Date.now();

        if (cavaProcess.running) {
            root._expectedStop = true;
            cavaProcess.running = false;
        } else {
            root.sync();
        }
    }

    function sync(): void {
        if (root.activeSurfaces <= 0) {
            if (cavaProcess.running) {
                root._expectedStop = true;
                cavaProcess.running = false;
            }
            return;
        }

        if (!root._probed) {
            root._probed = true;
            root._executablePath = SessionMonitor.findExecutable("cava");
            root.failed = root._executablePath.length === 0;
        }

        if (!root.failed && !cavaProcess.running)
            cavaProcess.running = true;
    }

    function handleFrame(line: string): void {
        const fields = line.split(";");
        const frame = [];
        let silent = true;

        for (let i = 0; i < fields.length; ++i) {
            const field = fields[i];
            if (field.length === 0)
                continue;

            const value = Number(field) / 1000;
            const normalized = Number.isFinite(value) ? Math.max(0, Math.min(1, value)) : 0;
            if (normalized > 0.001)
                silent = false;
            frame.push(normalized);
        }

        if (frame.length === 0)
            return;

        root._lastFrameAt = Date.now();

        // Once the spectrum has fully settled there is nothing new to paint;
        // skip the update so the wallpaper surface can idle while audio is
        // paused.
        if (silent && root._silent)
            return;

        root._silent = silent;
        root.values = frame;
    }

    Process {
        id: cavaProcess

        running: false

        command: root._executablePath.length > 0
            ? [root._executablePath, "-p", root.configPath]
            : []

        stdout: SplitParser {
            onRead: line => root.handleFrame(line)
        }

        onStarted: {
            root._expectedStop = false;
            root.failed = false;
            root._lastFrameAt = Date.now();
        }

        onExited: (exitCode, exitStatus) => {
            if (!root._expectedStop) {
                root.failed = true;
                root.values = [];
            }

            root._expectedStop = false;
            root.sync();
        }
    }

    Timer {
        interval: 3000
        repeat: true
        running: root.activeSurfaces > 0 && cavaProcess.running

        // PipeWire can suspend a capture stream across a lock or resume,
        // leaving Cava alive but silent. Restart it when frames stop arriving.
        onTriggered: {
            if (Date.now() - root._lastFrameAt > 2500)
                root.restart();
        }
    }
}
