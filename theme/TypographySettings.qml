pragma Singleton

import QtQuick
import qs.platform.settings

QtObject {
    id: root

    readonly property string defaultFamily: "Google Sans"
    readonly property string defaultMonoFamily: "Google Sans Code"
    readonly property string defaultEmojiFamily: ""

    readonly property var schema: ({
            "family": {
                type: "string",
                defaultValue: root.defaultFamily,
                label: qsTr("Interface font"),
                description: qsTr("Font family used across the shell. Leave empty to use the built-in default."),
                group: "font families",
                order: 10
            },
            "monoFamily": {
                type: "string",
                defaultValue: root.defaultMonoFamily,
                label: qsTr("Monospace font"),
                description: qsTr("Font family used for workspace numbers, clock digits and other fixed-width text. Leave empty to use the built-in default."),
                group: "font families",
                order: 20
            },
            "emojiFamily": {
                type: "string",
                defaultValue: root.defaultEmojiFamily,
                label: qsTr("Emoji font"),
                placeholder: qsTr("System default"),
                description: qsTr("Preferred emoji font family. Separate several families with commas. Leave empty to use the system default."),
                group: "font families",
                order: 30
            }
        })

    readonly property string family: root.normalized(SettingsService.value("typography", "family"), root.defaultFamily)
    readonly property string monoFamily: root.normalized(SettingsService.value("typography", "monoFamily"), root.defaultMonoFamily)
    readonly property string emojiFamily: root.normalized(SettingsService.value("typography", "emojiFamily"), root.defaultEmojiFamily)

    function normalized(value, fallback): string {
        const text = String(value ?? "").trim();
        return text.length > 0 ? text : fallback;
    }

    function setFamily(value): bool {
        return SettingsService.setValue("typography", "family", String(value ?? "").trim());
    }

    function setMonoFamily(value): bool {
        return SettingsService.setValue("typography", "monoFamily", String(value ?? "").trim());
    }

    function setEmojiFamily(value): bool {
        return SettingsService.setValue("typography", "emojiFamily", String(value ?? "").trim());
    }
}
