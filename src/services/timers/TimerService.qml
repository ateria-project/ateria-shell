pragma Singleton

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import Ateria.Files
import qs.src.services.notifications

// Pomodoro, stopwatch and countdown state for the timers widget. Running
// timers are anchored to wall-clock timestamps and persisted, so restarting
// the shell does not lose or reset them.
QtObject {
    id: root

    readonly property string dataDirectory: {
        let path = String(StandardPaths.writableLocation(StandardPaths.GenericDataLocation));
        if (path.startsWith("file://"))
            path = decodeURIComponent(path.slice(7));
        else if (path.startsWith("file:"))
            path = decodeURIComponent(path.slice(5));
        return path.replace(/\/+$/, "") + "/ateria";
    }
    readonly property string stateFile: root.dataDirectory + "/timers.json"

    property int focusTime: 25 * 60
    property int breakTime: 5 * 60
    property int longBreakTime: 15 * 60
    property int cyclesBeforeLongBreak: 4

    property bool pomodoroRunning: false
    property bool pomodoroBreak: false
    property int pomodoroCycle: 0
    property int pomodoroStart: 0
    property int pomodoroSecondsLeft: root.pomodoroLapDuration
    readonly property bool pomodoroLongBreak: root.pomodoroBreak
        && (root.pomodoroCycle + 1 === root.cyclesBeforeLongBreak)
    readonly property int pomodoroLapDuration: root.pomodoroLongBreak
        ? root.longBreakTime
        : (root.pomodoroBreak ? root.breakTime : root.focusTime)

    property bool stopwatchRunning: false
    property int stopwatchTime: 0
    property int stopwatchStart: 0

    property bool countdownRunning: false
    property int countdownDuration: 0
    property int countdownStart: 0
    property int countdownSecondsLeft: 0

    property bool restored: false

    function nowSeconds(): int {
        return Math.floor(Date.now() / 1000);
    }

    function nowTenths(): int {
        return Math.floor(Date.now() / 10);
    }

    function formatSeconds(total): string {
        const seconds = Math.max(0, Math.round(Number(total) || 0));
        const minutes = Math.floor(seconds / 60);
        return minutes + ":" + String(seconds % 60).padStart(2, "0");
    }

    // --- Persistence --------------------------------------------------------

    function persist(): void {
        if (!root.restored || !Files.mkpath(root.dataDirectory))
            return;
        writer.path = root.stateFile;
        writer.setText(JSON.stringify({
            "pomodoro": {
                "running": root.pomodoroRunning,
                "isBreak": root.pomodoroBreak,
                "start": root.pomodoroStart,
                "cycle": root.pomodoroCycle
            },
            "stopwatch": {
                "running": root.stopwatchRunning,
                "start": root.stopwatchStart
            },
            "countdown": {
                "running": root.countdownRunning,
                "duration": root.countdownDuration,
                "start": root.countdownStart
            }
        }) + "\n");
    }

    function restore(text): void {
        let state = {};
        try {
            state = JSON.parse(text) ?? {};
        } catch (error) {
            state = {};
        }

        const pomodoro = state.pomodoro ?? {};
        root.pomodoroRunning = pomodoro.running === true;
        root.pomodoroBreak = pomodoro.isBreak === true;
        root.pomodoroStart = Number(pomodoro.start) || 0;
        root.pomodoroCycle = Number(pomodoro.cycle) || 0;
        root.pomodoroSecondsLeft = root.pomodoroRunning
            ? Math.max(0, root.pomodoroLapDuration - (root.nowSeconds() - root.pomodoroStart))
            : Math.max(0, root.pomodoroLapDuration);

        const stopwatch = state.stopwatch ?? {};
        root.stopwatchRunning = stopwatch.running === true;
        root.stopwatchStart = Number(stopwatch.start) || 0;
        root.stopwatchTime = root.stopwatchRunning
            ? Math.max(0, root.nowTenths() - root.stopwatchStart)
            : 0;

        const countdown = state.countdown ?? {};
        root.countdownRunning = countdown.running === true;
        root.countdownDuration = Math.max(0, Number(countdown.duration) || 0);
        root.countdownStart = Number(countdown.start) || 0;
        root.countdownSecondsLeft = root.countdownRunning
            ? Math.max(0, root.countdownDuration - (root.nowSeconds() - root.countdownStart))
            : root.countdownDuration;

        root.restored = true;
    }

    // --- Pomodoro -----------------------------------------------------------

    function notify(title, message): void {
        NotificationService.notify(String(title), String(message));
    }

    function refreshPomodoro(): void {
        if (!root.pomodoroRunning) {
            root.pomodoroSecondsLeft = Math.max(0, root.pomodoroLapDuration);
            return;
        }

        if (root.nowSeconds() >= root.pomodoroStart + root.pomodoroLapDuration) {
            root.pomodoroBreak = !root.pomodoroBreak;
            root.pomodoroStart = root.nowSeconds();
            if (root.pomodoroBreak && (root.pomodoroCycle + 1 === root.cyclesBeforeLongBreak))
                root.notify("Pomodoro", qsTr("🌿 Long break: %1 minutes").arg(Math.floor(root.longBreakTime / 60)));
            else if (root.pomodoroBreak)
                root.notify("Pomodoro", qsTr("☕ Break: %1 minutes").arg(Math.floor(root.breakTime / 60)));
            else
                root.notify("Pomodoro", qsTr("🔴 Focus: %1 minutes").arg(Math.floor(root.focusTime / 60)));

            if (!root.pomodoroBreak)
                root.pomodoroCycle = (root.pomodoroCycle + 1) % Math.max(1, root.cyclesBeforeLongBreak);
            root.persist();
        }

        root.pomodoroSecondsLeft = root.pomodoroRunning
            ? Math.max(0, root.pomodoroLapDuration - (root.nowSeconds() - root.pomodoroStart))
            : Math.max(0, root.pomodoroLapDuration);
    }

    function togglePomodoro(): void {
        root.pomodoroRunning = !root.pomodoroRunning;
        if (root.pomodoroRunning)
            root.pomodoroStart = root.nowSeconds() + root.pomodoroSecondsLeft - root.pomodoroLapDuration;
        root.persist();
    }

    function resetPomodoro(): void {
        root.pomodoroRunning = false;
        root.pomodoroBreak = false;
        root.pomodoroStart = root.nowSeconds();
        root.pomodoroCycle = 0;
        root.pomodoroSecondsLeft = root.pomodoroLapDuration;
        root.persist();
    }

    // --- Stopwatch ----------------------------------------------------------

    function toggleStopwatch(): void {
        if (root.stopwatchRunning) {
            root.stopwatchRunning = false;
        } else {
            root.stopwatchRunning = true;
            root.stopwatchStart = root.nowTenths() - root.stopwatchTime;
        }
        root.persist();
    }

    function stopwatchReset(): void {
        root.stopwatchRunning = false;
        root.stopwatchTime = 0;
        root.persist();
    }

    // --- Countdown ----------------------------------------------------------

    function refreshCountdown(): void {
        if (!root.countdownRunning)
            return;
        const left = root.countdownDuration - (root.nowSeconds() - root.countdownStart);
        if (left <= 0) {
            root.countdownRunning = false;
            root.countdownDuration = 0;
            root.countdownSecondsLeft = 0;
            root.notify("Timers", qsTr("⏰ Countdown finished"));
            root.persist();
            return;
        }
        root.countdownSecondsLeft = left;
    }

    function addCountdownMinutes(minutes): void {
        const seconds = Math.max(0, Math.round(Number(minutes) || 0)) * 60;
        if (seconds === 0)
            return;
        if (root.countdownRunning) {
            root.countdownDuration += seconds;
        } else {
            root.countdownDuration += seconds;
            root.countdownSecondsLeft = root.countdownDuration;
        }
        root.persist();
    }

    function toggleCountdown(): void {
        if (root.countdownDuration <= 0)
            return;
        root.countdownRunning = !root.countdownRunning;
        if (root.countdownRunning)
            root.countdownStart = root.nowSeconds() - (root.countdownDuration - root.countdownSecondsLeft);
        root.persist();
    }

    function resetCountdown(): void {
        root.countdownRunning = false;
        root.countdownDuration = 0;
        root.countdownSecondsLeft = 0;
        root.persist();
    }

    // --- Ticking ------------------------------------------------------------

    property Timer pomodoroTimer: Timer {
        interval: 1000
        running: root.pomodoroRunning
        repeat: true
        onTriggered: root.refreshPomodoro()
    }

    property Timer stopwatchTimer: Timer {
        interval: 1000
        running: root.stopwatchRunning
        repeat: true
        onTriggered: root.stopwatchTime = root.nowTenths() - root.stopwatchStart
    }

    property Timer countdownTimer: Timer {
        interval: 1000
        running: root.countdownRunning
        repeat: true
        onTriggered: root.refreshCountdown()
    }

    Component.onCompleted: reader.path = root.stateFile

    property FileView reader: FileView {
        path: ""
        watchChanges: false
        printErrors: false

        onLoaded: root.restore(reader.text())
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound)
                console.warn("TimerService: could not read timers:", FileViewError.toString(error));
            root.restored = true;
        }
    }

    property FileView writer: FileView {
        path: ""
        atomicWrites: true
        preload: false
        watchChanges: false
        printErrors: false

        onSaveFailed: error => console.warn("TimerService: could not save timers:", FileViewError.toString(error))
    }
}
