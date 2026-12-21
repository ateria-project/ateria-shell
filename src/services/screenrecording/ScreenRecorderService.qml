pragma Singleton

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import Ateria.Files
import qs.src.core.settings
import qs.src.services.notifications

// Screen recording via gpu-screen-recorder. Start/stop is explicit, and both
// transitions have a watchdog instead of hanging forever.
QtObject {
    id: root

    readonly property string moviesDirectory: {
        let path = String(StandardPaths.writableLocation(StandardPaths.MoviesLocation));
        if (path.startsWith("file://"))
            path = decodeURIComponent(path.slice(7));
        else if (path.startsWith("file:"))
            path = decodeURIComponent(path.slice(5));
        return path.length > 0 ? path : String(Quickshell.env("HOME") ?? "") + "/Videos";
    }
    readonly property string configuredDirectory: String(SettingsStore.value("screenrecording", "outputDirectory") ?? "").trim()
    readonly property string outputDirectory: root.configuredDirectory.length > 0
        ? root.configuredDirectory
        : root.moviesDirectory + "/Screen Recordings"
    readonly property int frameRate: SettingsStore.value("screenrecording", "frameRate") === "30" ? 30 : 60
    readonly property bool recordAudio: SettingsStore.value("screenrecording", "recordAudio") !== false
    readonly property bool notifyOnStart: SettingsStore.value("screenrecording", "notifyOnStart") !== false
    readonly property bool busy: root.starting || root.recording || root.stopping
    readonly property string elapsedText: root.formatDuration(root.elapsedSeconds)

    property bool recording: false
    property bool starting: false
    property bool stopping: false
    property bool forcedStop: false
    property bool _failed: false
    property string lastError: ""
    property string outputPath: ""
    property string requestedScreen: ""
    property int elapsedSeconds: 0

    function initialize() {
        return true;
    }

    function formatDuration(totalSeconds: int): string {
        const seconds = Math.max(0, Math.floor(totalSeconds));
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor((seconds % 3600) / 60);
        const remainder = seconds % 60;
        const paddedMinutes = minutes < 10 ? "0" + minutes : String(minutes);
        const paddedSeconds = remainder < 10 ? "0" + remainder : String(remainder);
        return hours > 0
            ? String(hours) + ":" + paddedMinutes + ":" + paddedSeconds
            : paddedMinutes + ":" + paddedSeconds;
    }

    function start(screenName): bool {
        if (root.busy)
            return false;

        root.lastError = "";
        root.outputPath = "";
        root.forcedStop = false;
        root._failed = false;
        root.requestedScreen = String(screenName ?? "").trim();
        root.starting = true;
        startWatchdog.restart();
        if (!Files.mkpath(root.outputDirectory)) {
            root.fail(Files.lastError || "Could not create the recording folder");
            return false;
        }
        root.beginRecording();
        return true;
    }

    function beginRecording(): void {
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss");
        root.outputPath = root.outputDirectory + "/recording_" + stamp + ".mp4";
        const source = root.requestedScreen.length > 0 ? root.requestedScreen : "screen";
        const args = [
            "gpu-screen-recorder",
            "-w", source,
            "-c", "mp4",
            "-f", String(root.frameRate)
        ];
        if (root.recordAudio)
            args.push("-a", "default_output");
        args.push("-o", root.outputPath);
        recorderProcess.exec(args);
    }

    function stop(): void {
        if (!root.recording || root.stopping)
            return;
        root.stopping = true;
        stopWatchdog.restart();
        recorderProcess.signal(2);
    }

    function toggle(screenName): void {
        if (root.recording)
            root.stop();
        else
            root.start(screenName);
    }

    function fail(message): void {
        if (root._failed)
            return;
        root._failed = true;
        root.lastError = String(message ?? "").trim();
        NotificationService.notify("Screen recording failed",
            root.lastError.length > 0 ? root.lastError : "Recording stopped unexpectedly",
            "dialog-error");
        root.starting = false;
        root.stopping = false;
        root.recording = false;
        startWatchdog.stop();
        stopWatchdog.stop();
        elapsedTimer.stop();
        if (recorderProcess.running)
            recorderProcess.signal(9);
    }

    property Process recorderProcess: Process {
        stderr: StdioCollector {
            id: recorderError
            waitForEnd: true
        }
        onStarted: {
            root.starting = false;
            root.recording = true;
            root.stopping = false;
            root.lastError = "";
            root.elapsedSeconds = 0;
            startWatchdog.stop();
            elapsedTimer.start();
            if (root.notifyOnStart)
                NotificationService.notify("Screen recording started",
                    root.outputPath, "media-record");
        }
        onExited: (exitCode, exitStatus) => {
            const wasStopping = root.stopping;
            const wasForced = root.forcedStop;
            const alreadyFailed = root._failed;
            root.recording = false;
            root.starting = false;
            root.stopping = false;
            elapsedTimer.stop();
            stopWatchdog.stop();
            root.forcedStop = false;
            if (alreadyFailed)
                return;
            if (wasStopping) {
                if (!wasForced && exitCode === 0 && root.outputPath.length > 0) {
                    NotificationService.notify("Screen recording saved",
                        root.outputPath, "media-record");
                } else {
                    NotificationService.notify("Screen recording stopped",
                        root.outputPath.length > 0
                            ? "The file may be incomplete: " + root.outputPath
                            : "The recorder did not finish cleanly",
                        "dialog-warning");
                }
            } else if (exitCode !== 0) {
                root.fail(String(recorderError.text || "").trim()
                    || "Screen recording stopped unexpectedly");
            } else if (root.outputPath.length > 0) {
                NotificationService.notify("Screen recording stopped",
                    root.outputPath, "media-record");
            }
        }
    }

    property Timer elapsedTimer: Timer {
        interval: 1000
        repeat: true
        onTriggered: root.elapsedSeconds += 1
    }

    property Timer startWatchdog: Timer {
        interval: 10000
        repeat: false
        onTriggered: {
            if (root.starting)
                root.fail("Screen recording did not start in time");
        }
    }

    property Timer stopWatchdog: Timer {
        interval: 8000
        repeat: false
        onTriggered: {
            if (root.stopping) {
                root.forcedStop = true;
                recorderProcess.signal(9);
            }
        }
    }
}
