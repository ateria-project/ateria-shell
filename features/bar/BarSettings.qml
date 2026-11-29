pragma Singleton

import QtQuick
import qs.platform.settings

QtObject {
    id: root

    readonly property string topPosition: "top"
    readonly property string bottomPosition: "bottom"

    readonly property var schema: ({
            "position": {
                type: "enum",
                defaultValue: root.topPosition,
                options: [
                    { id: root.topPosition, label: qsTr("Top") },
                    { id: root.bottomPosition, label: qsTr("Bottom") }
                ],
                label: qsTr("Bar position"),
                description: qsTr("Places the bar along the top or bottom edge of the screen."),
                group: "bar",
                order: 5
            },
            "combineWorkspacesAndWindows": {
                type: "bool",
                defaultValue: false,
                label: qsTr("Combine Workspaces and Windows"),
                description: qsTr("Groups windows together with their workspace indicators on the taskbar."),
                group: "bar",
                order: 10
            },
            "showWorkspaceNumbers": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Show Workspace Numbers"),
                description: qsTr("Shows the workspace number pills inside the grouped taskbar."),
                group: "bar",
                order: 15
            },
            "showWorkspaceNumbersOnHover": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Show Workspace Numbers on Hover"),
                description: qsTr("Shows all workspace numbers while hovering over the workspace switcher."),
                group: "bar",
                order: 16
            },
            "alwaysShowWorkspaceNumbers": {
                type: "bool",
                defaultValue: false,
                label: qsTr("Always Show Workspace Numbers"),
                description: qsTr("Keeps every workspace number visible in the workspace switcher instead of only on hover."),
                group: "bar",
                order: 17
            },
            "useAppIcons": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Use App Icons"),
                description: qsTr("Displays application icons instead of app initials in the window switcher."),
                group: "bar",
                order: 20
            },
            "systemTrayExpanded": {
                type: "bool",
                defaultValue: false,
                label: qsTr("Expand System Tray"),
                description: qsTr("Keeps the system tray expanded across shell restarts."),
                group: "bar",
                order: 25
            },
            "showClockBackground": {
                type: "bool",
                defaultValue: false,
                label: qsTr("Show Clock Background"),
                description: qsTr("Keeps a background pill behind the date and time, like the status area."),
                group: "bar",
                order: 30
            }
        })

    readonly property string position: SettingsService.value("bar", "position") ?? root.topPosition
    readonly property bool barAtBottom: root.position === root.bottomPosition
    readonly property bool combineWorkspacesAndWindows: SettingsService.value("bar", "combineWorkspacesAndWindows")
    readonly property bool showWorkspaceNumbers: SettingsService.value("bar", "showWorkspaceNumbers")
    readonly property bool showWorkspaceNumbersOnHover: SettingsService.value("bar", "showWorkspaceNumbersOnHover")
    readonly property bool alwaysShowWorkspaceNumbers: SettingsService.value("bar", "alwaysShowWorkspaceNumbers")
    readonly property bool useAppIcons: SettingsService.value("bar", "useAppIcons")
    readonly property bool systemTrayExpanded: SettingsService.value("bar", "systemTrayExpanded")
    readonly property bool showClockBackground: SettingsService.value("bar", "showClockBackground")

    function setPosition(value) {
        return SettingsService.setValue("bar", "position", value);
    }

    function resetPosition() {
        return SettingsService.reset("bar", "position");
    }

    function setCombineWorkspacesAndWindows(value) {
        return SettingsService.setValue("bar", "combineWorkspacesAndWindows", value);
    }

    function resetCombineWorkspacesAndWindows() {
        return SettingsService.reset("bar", "combineWorkspacesAndWindows");
    }

    function setShowWorkspaceNumbers(value) {
        return SettingsService.setValue("bar", "showWorkspaceNumbers", value);
    }

    function resetShowWorkspaceNumbers() {
        return SettingsService.reset("bar", "showWorkspaceNumbers");
    }

    function setShowWorkspaceNumbersOnHover(value) {
        return SettingsService.setValue("bar", "showWorkspaceNumbersOnHover", value);
    }

    function resetShowWorkspaceNumbersOnHover() {
        return SettingsService.reset("bar", "showWorkspaceNumbersOnHover");
    }

    function setAlwaysShowWorkspaceNumbers(value) {
        return SettingsService.setValue("bar", "alwaysShowWorkspaceNumbers", value);
    }

    function resetAlwaysShowWorkspaceNumbers() {
        return SettingsService.reset("bar", "alwaysShowWorkspaceNumbers");
    }

    function setUseAppIcons(value) {
        return SettingsService.setValue("bar", "useAppIcons", value);
    }

    function resetUseAppIcons() {
        return SettingsService.reset("bar", "useAppIcons");
    }

    function setSystemTrayExpanded(value) {
        return SettingsService.setValue("bar", "systemTrayExpanded", value);
    }

    function resetSystemTrayExpanded() {
        return SettingsService.reset("bar", "systemTrayExpanded");
    }

    function setShowClockBackground(value) {
        return SettingsService.setValue("bar", "showClockBackground", value);
    }

    function resetShowClockBackground() {
        return SettingsService.reset("bar", "showClockBackground");
    }
}
