pragma Singleton

import QtQuick
import QtQuick.Controls
import Quickshell.Io
import "AppearanceSchedule.js" as AppearanceSchedule

QtObject {
    id: root

    readonly property string mode: AppearanceSettings.mode
    readonly property bool systemPreferenceAvailable: Application.styleHints.colorScheme !== Qt.ColorScheme.Unknown
    // Unknown means no desktop preference is available; use the documented
    // dark fallback instead of guessing light.
    readonly property bool systemPrefersDark: Application.styleHints.colorScheme !== Qt.ColorScheme.Light

    // Incremented whenever the wall clock or a schedule input changes. The
    // time-dependent bindings below read this value so they can be refreshed
    // on demand without polling.
    property int scheduleGeneration: 0

    readonly property int secondsSinceMidnight: {
        const dependency = root.scheduleGeneration;
        const now = new Date();
        return now.getHours() * 3600 + now.getMinutes() * 60 + now.getSeconds();
    }

    readonly property var schedule: AppearanceSchedule.resolve(
        root.secondsSinceMidnight,
        AppearanceSettings.lightStart,
        AppearanceSettings.darkStart)

    readonly property bool darkMode: {
        switch (root.mode) {
        case AppearanceSettings.lightMode:
            return false;
        case AppearanceSettings.systemMode:
            return root.systemPrefersDark;
        case AppearanceSettings.scheduledMode:
            return root.schedule.dark;
        default:
            return true;
        }
    }

    readonly property string notice: root.mode === AppearanceSettings.systemMode && !root.systemPreferenceAvailable
        ? qsTr("The desktop appearance preference is unavailable. Falling back to the dark theme.")
        : ""

    function refreshSchedule(): void {
        root.scheduleGeneration++;
    }

    function updateTimer(): void {
        if (root.mode !== AppearanceSettings.scheduledMode) {
            scheduleTimer.stop();
            return;
        }

        // One single-shot timer bounded to the next scheme change. There is no
        // polling while the scheduled scheme is settled.
        const delay = Math.max(1, root.schedule.delaySeconds);
        scheduleTimer.interval = Math.min(delay, 2147483) * 1000;
        scheduleTimer.restart();
    }

    onModeChanged: root.refreshSchedule()
    onScheduleGenerationChanged: root.updateTimer()
    onSystemPrefersDarkChanged: root.refreshSchedule()

    Component.onCompleted: {
        root.refreshSchedule();
        root.syncWakeWatcher();
    }

    property Connections appearanceConnections: Connections {
        target: AppearanceSettings

        function onLightStartChanged(): void {
            root.refreshSchedule();
        }

        function onDarkStartChanged(): void {
            root.refreshSchedule();
        }
    }

    property Connections systemAppearanceConnections: Connections {
        target: Application.styleHints

        function onColorSchemeChanged(): void {
            if (root.mode === AppearanceSettings.systemMode)
                root.refreshSchedule();
        }
    }

    property Timer scheduleTimer: Timer {
        repeat: false

        onTriggered: root.refreshSchedule()
    }

    // A single-shot timer cannot observe time spent suspended, so refresh the
    // schedule when logind reports that the machine has woken up. The watcher
    // only runs while scheduled mode is active; if dbus-monitor is missing the
    // timer still refreshes the scheme after it fires.
    readonly property bool wakeWatcherNeeded: root.mode === AppearanceSettings.scheduledMode

    onWakeWatcherNeededChanged: root.syncWakeWatcher()

    function syncWakeWatcher(): void {
        if (root.wakeWatcherNeeded) {
            if (!wakeWatcher.running)
                wakeWatcher.running = true;
        } else {
            wakeWatcher.running = false;
        }
    }

    property Process wakeWatcher: Process {
        running: false
        command: [
            "dbus-monitor",
            "--system",
            "type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'"
        ]

        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("PrepareForSleep") !== -1)
                    root.refreshSchedule();
            }
        }
    }
}
