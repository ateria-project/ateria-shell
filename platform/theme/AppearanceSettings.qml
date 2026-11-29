pragma Singleton

import QtQuick
import qs.platform.settings

QtObject {
    id: root

    readonly property string lightMode: "light"
    readonly property string darkMode: "dark"
    readonly property string systemMode: "system"
    readonly property string scheduledMode: "scheduled"

    readonly property string defaultLightStart: "07:00"
    readonly property string defaultDarkStart: "19:00"

    readonly property var schema: ({
            "mode": {
                type: "enum",
                defaultValue: root.darkMode,
                options: [
                    { id: root.lightMode, label: qsTr("Light") },
                    { id: root.darkMode, label: qsTr("Dark") },
                    { id: root.systemMode, label: qsTr("Follow system") },
                    { id: root.scheduledMode, label: qsTr("Scheduled") }
                ],
                label: qsTr("Appearance mode"),
                description: qsTr("Choose a fixed light or dark theme, follow the desktop appearance preference, or switch on a daily schedule."),
                group: "appearance",
                order: 10
            },
            "lightStart": {
                type: "string",
                defaultValue: root.defaultLightStart,
                placeholder: root.defaultLightStart,
                label: qsTr("Light theme starts"),
                description: qsTr("Time of day for the light theme in 24-hour HH:MM format. Used when the appearance mode is Scheduled."),
                group: "schedule",
                order: 20
            },
            "darkStart": {
                type: "string",
                defaultValue: root.defaultDarkStart,
                placeholder: root.defaultDarkStart,
                label: qsTr("Dark theme starts"),
                description: qsTr("Time of day for the dark theme in 24-hour HH:MM format. Used when the appearance mode is Scheduled."),
                group: "schedule",
                order: 30
            },
            "reducedMotion": {
                type: "bool",
                defaultValue: false,
                label: qsTr("Reduce motion"),
                description: qsTr("Disables nonessential transitions and shortens spatial animations across the shell."),
                group: "motion",
                order: 40
            },
            "showExampleFeature": {
                type: "bool",
                defaultValue: false,
                label: qsTr("Show example feature"),
                description: qsTr("Developer option that reveals the example settings category. Leave this off for normal use."),
                group: "developer",
                order: 50
            }
        })

    readonly property string mode: SettingsService.value("appearance", "mode") ?? root.darkMode
    readonly property string lightStart: SettingsService.value("appearance", "lightStart") ?? root.defaultLightStart
    readonly property string darkStart: SettingsService.value("appearance", "darkStart") ?? root.defaultDarkStart
    readonly property bool reducedMotion: SettingsService.value("appearance", "reducedMotion") ?? false
    readonly property bool showExampleFeature: SettingsService.value("appearance", "showExampleFeature") ?? false

    function setMode(value): bool {
        return SettingsService.setValue("appearance", "mode", value);
    }

    function setLightStart(value): bool {
        return SettingsService.setValue("appearance", "lightStart", String(value ?? "").trim());
    }

    function setDarkStart(value): bool {
        return SettingsService.setValue("appearance", "darkStart", String(value ?? "").trim());
    }

    function setReducedMotion(value): bool {
        return SettingsService.setValue("appearance", "reducedMotion", value);
    }

    function setShowExampleFeature(value): bool {
        return SettingsService.setValue("appearance", "showExampleFeature", value);
    }
}
