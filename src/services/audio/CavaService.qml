pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Ateria.Audio
import Ateria.Session
import qs.src.core.settings
import "CavaConfig.js" as CavaConfig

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

    readonly property string configPath: Quickshell.cachePath("ateria-cava.conf")
    readonly property int barCount: Math.max(1,
        Number(SettingsStore.value("wallpaper", "visualizerBarCount") ?? 96))
    readonly property int refreshRate: Math.max(1,
        Number(SettingsStore.value("wallpaper", "visualizerRefreshRate") ?? 60))
    readonly property string presetId: String(
        SettingsStore.value("wallpaper", "visualizerPreset") ?? "balanced")
    readonly property string configText: CavaConfig.build(
        root.presetId, root.barCount, root.refreshRate)
    readonly property bool available: root._executablePath.length > 0
    readonly property bool running: cavaProcess.running

    // Normalized 0..1 values for one frame.
    property CavaSpectrum spectrum: CavaSpectrum {}
    readonly property var values: root.spectrum.values
    property int collapseDuration: 300

    property int activeSurfaces: 0
    property bool _probed: false
    property string _executablePath: ""
    property bool failed: false
    property bool _expectedStop: false
    property bool _configReady: false
    property bool _readyToWrite: false
    property bool _configWriting: false
    property bool _configWritePending: false
    property bool _cavaStopping: false
    property int _failureCount: 0

    function scheduleConfigWrite(): void {
        if (root._readyToWrite)
            configDebounce.restart();
    }

    function stopCava(): void {
        if (!cavaProcess.running && !root._cavaStopping)
            return;

        // Wait for onExited before allowing another process to start. Starting
        // immediately can leave two capture clients fighting over PipeWire and
        // can clear the bars when the delayed exit from the old process lands.
        root._expectedStop = true;
        root._cavaStopping = true;
        cavaProcess.running = false;
    }

    function scheduleRetry(): void {
        if (root.activeSurfaces <= 0)
            return;

        // Keep retrying while the visualizer is wanted. A slow or transiently
        // broken capture should recover without restarting the shell.
        root._failureCount = Math.min(6, root._failureCount + 1);
        retryTimer.interval = Math.min(30000,
            1000 * Math.pow(2, root._failureCount - 1));
        retryTimer.restart();
    }

    function writeConfig(): void {
        // A settings change is also an explicit retry request.
        configDebounce.stop();
        root._failureCount = 0;
        root.failed = false;
        retryTimer.stop();

        root._configWritePending = true;
        if (root._configWriting)
            return;

        root._configWriting = true;
        root._configWritePending = false;
        root._configReady = false;
        configWriter.setText(root.configText);

        // Stop the old process while the new config is written. `onExited`
        // starts it again with the updated bar count and refresh rate.
        root.stopCava();
    }

    function finishConfigWrite(): void {
        root._configWriting = false;
        root._configReady = true;

        // A second setting can arrive while the previous file is still being
        // written. Write the latest values before restarting Cava.
        if (root._configWritePending) {
            root.writeConfig();
            return;
        }

        root.sync();
    }

    function acquire(): void {
        // Start from a clean probe each time the visualizer becomes visible so
        // installing Cava or recovering from a transient failure needs no
        // shell restart. A failure that happens while visible is not retried
        // in a tight loop.
        if (root.activeSurfaces === 0) {
            root._probed = false;
            root.failed = false;
            root._failureCount = 0;
            retryTimer.stop();
        }

        root.activeSurfaces += 1;
        root.sync();
    }

    function release(): void {
        if (root.activeSurfaces <= 0)
            return;

        root.activeSurfaces -= 1;
        if (root.activeSurfaces === 0)
            root.spectrum.reset();
        root.sync();
    }

    function restart(): void {
        if (root.activeSurfaces <= 0)
            return;

        root.failed = false;
        root._probed = false;
        root._failureCount = 0;
        retryTimer.stop();
        root.spectrum.beginStream();

        if (cavaProcess.running || root._cavaStopping)
            root.stopCava();
        else
            root.sync();
    }

    function sync(): void {
        if (root.activeSurfaces <= 0) {
            retryTimer.stop();
            configDebounce.stop();
            if (cavaProcess.running && !root._cavaStopping) {
                root._expectedStop = true;
                root._cavaStopping = true;
                cavaProcess.running = false;
            }
            return;
        }

        if (!root._probed) {
            root._probed = true;
            root._executablePath = SessionMonitor.findExecutable("cava");
        }

        if (root._executablePath.length === 0) {
            root.failed = true;
            return;
        }

        if (root._readyToWrite && !root._configReady && !root._configWriting) {
            root.writeConfig();
            return;
        }

        if (!root.failed && root._configReady && !root._cavaStopping && !cavaProcess.running)
            cavaProcess.running = true;
    }

    onBarCountChanged: root.scheduleConfigWrite()
    onRefreshRateChanged: root.scheduleConfigWrite()
    onPresetIdChanged: root.scheduleConfigWrite()

    Component.onCompleted: {
        root._readyToWrite = true;
        if (root.activeSurfaces > 0)
            root.writeConfig();
    }

    // Coalesce slider changes into one write/restart.
    Timer {
        id: configDebounce

        interval: 150
        repeat: false
        onTriggered: root.writeConfig()
    }

    // Cava normally exits on SIGTERM. Do not let a wedged process hold the
    // service in its stopping state forever.
    Timer {
        id: stopKillTimer

        interval: 2000
        repeat: false
        running: root._cavaStopping
        onTriggered: {
            if (cavaProcess.running) {
                cavaProcess.signal(9);
                return;
            }

            // The process is already gone; clear a missed exit callback.
            root._cavaStopping = false;
            root.sync();
        }
    }

    // A dedicated writer avoids sharing the read state with anything else and
    // gives us an explicit completion signal before Cava is restarted.
    property FileView configWriter: FileView {
        path: root.configPath
        atomicWrites: true
        preload: false
        watchChanges: false
        printErrors: false

        onSaved: root.finishConfigWrite()
        onSaveFailed: error => {
            console.warn("CavaService: could not write config:",
                         FileViewError.toString(error));
            root.finishConfigWrite();
        }
    }

    Process {
        id: cavaProcess

        running: false

        command: root._executablePath.length > 0
            ? [root._executablePath, "-p", root.configPath]
            : []

        stdout: SplitParser {
            onRead: line => {
                if (root.spectrum.consumeLine(line)) {
                    silenceWatchdog.restart();
                    if (root._failureCount > 0) {
                        root._failureCount = 0;
                        retryTimer.stop();
                    }
                }
            }
        }

        onStarted: {
            root._expectedStop = false;
            root._cavaStopping = false;
            root.failed = false;
            root.spectrum.beginStream();
            silenceWatchdog.restart();
        }

        onExited: (exitCode, exitStatus) => {
            silenceWatchdog.stop();
            if (!root._expectedStop) {
                root.failed = true;
                root.spectrum.reset();
                root.scheduleRetry();
            }

            root._expectedStop = false;
            root._cavaStopping = false;
            root.sync();
        }
    }

    Timer {
        id: retryTimer

        repeat: false
        onTriggered: {
            if (root.activeSurfaces <= 0)
                return;

            root.failed = false;
            root.spectrum.beginStream();
            root.sync();
        }
    }

    Timer {
        id: silenceWatchdog

        interval: 15000
        repeat: false

        // PipeWire can suspend a capture stream across a lock or resume,
        // leaving Cava alive but silent. Only wake if no valid frame arrives
        // within the grace period.
        onTriggered: {
            if (root.activeSurfaces > 0 && cavaProcess.running)
                root.restart();
        }
    }
}
