pragma Singleton

import QtQuick
import qs.platform.settings

QtObject {
    id: root

    readonly property var schema: ({
            "notifyOnStart": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Notify when recording starts"),
                description: qsTr("Show a notification when screen recording starts. Other recording alerts are always shown."),
                group: "notifications",
                order: 10
            }
        })

    readonly property bool notifyOnStart: SettingsService.value("screenrecording", "notifyOnStart") ?? true

    function setNotifyOnStart(value): bool {
        return SettingsService.setValue("screenrecording", "notifyOnStart", value);
    }
}
