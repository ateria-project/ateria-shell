pragma Singleton

import QtQuick
import qs.platform.settings

QtObject {
    id: root

    readonly property int displayOffDefault: 5
    readonly property int lockDefault: 10
    readonly property int suspendDefault: 30

    readonly property var schema: ({
            "displayOffMinutes": {
                type: "int",
                defaultValue: root.displayOffDefault,
                minimum: 0,
                maximum: 240,
                stepSize: 1,
                label: qsTr("Turn off display after"),
                description: qsTr("Minutes of inactivity before Niri powers off the displays. Set to 0 to disable."),
                group: "idle",
                order: 10
            },
            "lockMinutes": {
                type: "int",
                defaultValue: root.lockDefault,
                minimum: 0,
                maximum: 240,
                stepSize: 1,
                label: qsTr("Lock after"),
                description: qsTr("Minutes of inactivity before the session is locked. Set to 0 to disable idle locking."),
                group: "idle",
                order: 20
            },
            "suspendEnabled": {
                type: "bool",
                defaultValue: false,
                label: qsTr("Suspend when idle"),
                description: qsTr("Suspend the machine after the configured idle period. The session is locked first."),
                group: "suspend",
                order: 30
            },
            "suspendMinutes": {
                type: "int",
                defaultValue: root.suspendDefault,
                minimum: 0,
                maximum: 480,
                stepSize: 1,
                label: qsTr("Suspend after"),
                description: qsTr("Minutes of inactivity before suspending. Only used when Suspend when idle is enabled."),
                group: "suspend",
                order: 40
            },
            "inhibitDuringPlayback": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Stay awake during media playback"),
                description: qsTr("Skip idle actions while a media player is playing."),
                group: "inhibitors",
                order: 50
            },
            "inhibitDuringRecording": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Stay awake while recording"),
                description: qsTr("Skip idle actions while the screen recorder is running."),
                group: "inhibitors",
                order: 60
            }
        })

    readonly property int displayOffMinutes: SettingsService.value("session", "displayOffMinutes") ?? root.displayOffDefault
    readonly property int lockMinutes: SettingsService.value("session", "lockMinutes") ?? root.lockDefault
    readonly property bool suspendEnabled: SettingsService.value("session", "suspendEnabled") ?? false
    readonly property int suspendMinutes: SettingsService.value("session", "suspendMinutes") ?? root.suspendDefault
    readonly property bool inhibitDuringPlayback: SettingsService.value("session", "inhibitDuringPlayback") ?? true
    readonly property bool inhibitDuringRecording: SettingsService.value("session", "inhibitDuringRecording") ?? true

    function setDisplayOffMinutes(value): bool {
        return SettingsService.setValue("session", "displayOffMinutes", value);
    }

    function setLockMinutes(value): bool {
        return SettingsService.setValue("session", "lockMinutes", value);
    }

    function setSuspendEnabled(value): bool {
        return SettingsService.setValue("session", "suspendEnabled", value);
    }

    function setSuspendMinutes(value): bool {
        return SettingsService.setValue("session", "suspendMinutes", value);
    }

    function setInhibitDuringPlayback(value): bool {
        return SettingsService.setValue("session", "inhibitDuringPlayback", value);
    }

    function setInhibitDuringRecording(value): bool {
        return SettingsService.setValue("session", "inhibitDuringRecording", value);
    }
}
