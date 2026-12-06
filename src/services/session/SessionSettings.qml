pragma Singleton

import QtQuick
import qs.src.core.settings

// Typed view of the session/idle settings namespace.
QtObject {
    id: root

    readonly property int displayOffMinutes: SettingsStore.value("session", "displayOffMinutes") ?? 5
    readonly property int idleDimSeconds: SettingsStore.value("session", "idleDimSeconds") ?? 10
    readonly property int lockMinutes: SettingsStore.value("session", "lockMinutes") ?? 10
    readonly property bool suspendEnabled: SettingsStore.value("session", "suspendEnabled") === true
    readonly property int suspendMinutes: SettingsStore.value("session", "suspendMinutes") ?? 30
    readonly property bool inhibitDuringPlayback: SettingsStore.value("session", "inhibitDuringPlayback") !== false
    readonly property bool inhibitDuringRecording: SettingsStore.value("session", "inhibitDuringRecording") !== false
}
