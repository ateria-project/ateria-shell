pragma Singleton

import QtCore
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    readonly property string moviesDirectory: {
        const location = StandardPaths.writableLocation(StandardPaths.MoviesLocation);
        const decoded = decodeURIComponent(String(location).replace(/^file:\/\//, ""));
        return decoded.length > 0
            ? decoded
            : String(Quickshell.env("HOME") ?? "") + "/Videos";
    }
    readonly property string outputDirectory: root.moviesDirectory + "/Screen Recordings"
    readonly property bool recording: recorderProcess.running
    readonly property bool busy: root.starting || root.recording || root.stopping
    readonly property string elapsedText: root.formatDuration(root.elapsedSeconds)

    property bool starting: false
    property bool stopping: false
    property bool forcedStop: false
    property string lastError: ""
    property string outputPath: ""
    property string requestedScreen: ""
    property real startedAt: 0
    property int elapsedSeconds: 0

    function formatDuration(totalSeconds: int): string {
        const seconds = Math.max(0, Math.floor(totalSeconds));
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor((seconds % 3600) / 60);
        const remainder = seconds % 60;
        const paddedMinutes = minutes < 10 ? "0" + minutes : String(minutes);
        const paddedSeconds = remainder < 10 ? "0" + remainder : String(remainder);
        return hours > 0 ? String(hours) + ":" + paddedMinutes + ":" + paddedSeconds : paddedMinutes + ":" + paddedSeconds;
    }

    function notify(title, body, urgency): void {
        const args = ["notify-send", "-e", "-a", "Ateria", "-t", urgency === "critical" ? "8000" : "3000"];
        if (urgency.length > 0)
            args.push("-u", urgency);
        args.push(title, body);
        Quickshell.execDetached(args);
    }

    function outputFileName(): string {
        const separator = root.outputPath.lastIndexOf("/");
        return separator >= 0 ? root.outputPath.slice(separator + 1) : root.outputPath;
    }

    function toggle(screenName): void {
        if (root.recording) {
            root.stop();
            return;
        }

        root.start(screenName);
    }

    function start(screenName): bool {
        if (root.busy)
            return false;

        root.lastError = "";
        root.outputPath = "";
        root.forcedStop = false;
        root.requestedScreen = String(screenName ?? "").trim();
        root.starting = true;
        startWatchdog.restart();
        prepareProcess.exec(["mkdir", "-p", "--", root.outputDirectory]);
        return true;
    }

    function stop(): void {
        if (!root.recording || root.stopping)
            return;

        root.stopping = true;
        stopWatchdog.restart();
        recorderProcess.signal(2);
    }

    function fail(message): void {
        root.lastError = String(message ?? "").trim();
        root.starting = false;
        root.stopping = false;
        startWatchdog.stop();
        stopWatchdog.stop();
        forceKillWatchdog.stop();
        root.notify("Screen recording failed", root.lastError, "critical");
    }

    property Process prepareProcess: Process {
        id: prepareProcess

        stderr: StdioCollector {
            id: prepareError
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.fail(prepareError.text.length > 0
                    ? prepareError.text
                    : "Could not create the recording folder (exit code " + exitCode + ")");
                return;
            }

            const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss");
            root.outputPath = root.outputDirectory + "/recording_" + stamp + ".mp4";
            const captureSource = root.requestedScreen.length > 0 ? root.requestedScreen : "screen";
            recorderProcess.exec([
                "gpu-screen-recorder",
                "-w", captureSource,
                "-c", "mp4",
                "-f", "60",
                "-a", "default_output",
                "-o", root.outputPath
            ]);
        }

    }

    property Process recorderProcess: Process {
        id: recorderProcess

        stderr: StdioCollector {
            id: recorderError
            waitForEnd: true
        }

        onStarted: {
            root.starting = false;
            root.lastError = "";
            startWatchdog.stop();
            root.startedAt = Date.now();
            root.elapsedSeconds = 0;
            if (ScreenRecorderSettings.notifyOnStart)
                root.notify("Screen recording started", "", "");
        }

        onExited: (exitCode, exitStatus) => {
            const wasStopping = root.stopping;
            const wasForced = root.forcedStop;
            root.starting = false;
            root.stopping = false;
            root.forcedStop = false;
            root.startedAt = 0;
            startWatchdog.stop();
            stopWatchdog.stop();
            forceKillWatchdog.stop();

            if (wasStopping) {
                if (exitCode === 0 && !wasForced)
                    root.notify("Screen recording saved", "Saved to " + root.outputPath, "");
                else
                    root.notify("Screen recording stopped", "The file may be incomplete: " + root.outputPath, "critical");
                return;
            }

            if (exitCode !== 0) {
                root.lastError = recorderError.text.length > 0
                    ? recorderError.text
                    : "Screen recorder exited with code " + exitCode;
                root.notify("Screen recording failed", root.lastError, "critical");
                return;
            }

            root.notify("Screen recording stopped", "The recorder exited on its own: " + root.outputFileName(), "");
        }

    }

    property Timer startWatchdog: Timer {
        id: startWatchdog

        interval: 10000
        repeat: false
        onTriggered: {
            if (root.starting && !root.recording)
                root.fail("Could not start gpu-screen-recorder");
        }
    }

    property Timer elapsedTimer: Timer {
        id: elapsedTimer

        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.elapsedSeconds = Math.max(0, Math.floor((Date.now() - root.startedAt) / 1000))
    }

    property Timer stopWatchdog: Timer {
        id: stopWatchdog

        interval: 8000
        repeat: false
        onTriggered: {
            if (recorderProcess.running) {
                root.forcedStop = true;
                recorderProcess.signal(15);
                forceKillWatchdog.restart();
            }
        }
    }

    property Timer forceKillWatchdog: Timer {
        id: forceKillWatchdog

        interval: 4000
        repeat: false
        onTriggered: if (recorderProcess.running)
            recorderProcess.signal(9)
    }
}
