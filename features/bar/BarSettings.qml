pragma Singleton

import QtQuick
import qs.platform.settings

QtObject {
    id: root

    readonly property string topPosition: "top"
    readonly property string bottomPosition: "bottom"

    readonly property string clockFormat12h: "12h"
    readonly property string clockFormat24h: "24h"
    readonly property string dateOrderDayMonth: "dayMonth"
    readonly property string dateOrderMonthDay: "monthDay"
    readonly property string dateOrderYearMonthDay: "yearMonthDay"
    readonly property string weekdayStyleShort: "short"
    readonly property string weekdayStyleLong: "long"
    readonly property string monthStyleLong: "long"
    readonly property string monthStyleShort: "short"
    readonly property string monthStyleNumeric: "numeric"

    readonly property string launcherIconDefault: "default"
    readonly property string launcherIconDistro: "distro"
    readonly property string launcherIconCustom: "custom"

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
            },
            "clockFormat": {
                type: "enum",
                defaultValue: root.clockFormat12h,
                options: [
                    { id: root.clockFormat12h, label: qsTr("12-hour (AM/PM)") },
                    { id: root.clockFormat24h, label: qsTr("24-hour") }
                ],
                label: qsTr("Time format"),
                description: qsTr("Switches between 12-hour time with AM/PM and 24-hour time."),
                group: "clock",
                order: 40
            },
            "clockTabularNumbers": {
                type: "bool",
                defaultValue: false,
                label: qsTr("Tabular numbers"),
                description: qsTr("Uses fixed-width digits so the clock does not shift as the time changes. Requires a font with OpenType tabular number support."),
                group: "clock",
                order: 42
            },
            "clockShowSeconds": {
                type: "bool",
                defaultValue: false,
                label: qsTr("Show seconds"),
                description: qsTr("Adds seconds to the clock and updates it every second."),
                group: "clock",
                order: 45
            },
            "clockShowDate": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Show date"),
                description: qsTr("Displays the date next to the time."),
                group: "clock",
                order: 50
            },
            "clockDateOrder": {
                type: "enum",
                defaultValue: root.dateOrderDayMonth,
                options: [
                    { id: root.dateOrderDayMonth, label: qsTr("Day month") },
                    { id: root.dateOrderMonthDay, label: qsTr("Month day") },
                    { id: root.dateOrderYearMonthDay, label: qsTr("Year month day (ISO)") }
                ],
                label: qsTr("Date order"),
                description: qsTr("Arranges the date parts. Year month day uses an ISO-style numeric layout."),
                group: "clock",
                order: 55
            },
            "clockShowWeekday": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Show weekday"),
                description: qsTr("Includes the day of the week in the date."),
                group: "clock",
                order: 60
            },
            "clockWeekdayStyle": {
                type: "enum",
                defaultValue: root.weekdayStyleShort,
                options: [
                    { id: root.weekdayStyleShort, label: qsTr("Short (Mon)") },
                    { id: root.weekdayStyleLong, label: qsTr("Full (Monday)") }
                ],
                label: qsTr("Weekday style"),
                description: qsTr("Uses either the abbreviated or full weekday name."),
                group: "clock",
                order: 65
            },
            "clockShowDay": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Show day"),
                description: qsTr("Includes the day of the month in the date."),
                group: "clock",
                order: 70
            },
            "clockShowMonth": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Show month"),
                description: qsTr("Includes the month in the date."),
                group: "clock",
                order: 75
            },
            "clockMonthStyle": {
                type: "enum",
                defaultValue: root.monthStyleLong,
                options: [
                    { id: root.monthStyleLong, label: qsTr("Full (November)") },
                    { id: root.monthStyleShort, label: qsTr("Short (Nov)") },
                    { id: root.monthStyleNumeric, label: qsTr("Numeric (11)") }
                ],
                label: qsTr("Month style"),
                description: qsTr("Uses the full month name, an abbreviation, or a number."),
                group: "clock",
                order: 80
            },
            "clockShowYear": {
                type: "bool",
                defaultValue: false,
                label: qsTr("Show year"),
                description: qsTr("Includes the year in the date."),
                group: "clock",
                order: 85
            },
            "clockDateSeparator": {
                type: "string",
                defaultValue: "   •   ",
                placeholder: "   •   ",
                label: qsTr("Date and time separator"),
                description: qsTr("Text shown between the date and the time. Leave empty for a single space."),
                group: "clock",
                order: 90
            },
            "launcherIcon": {
                type: "enum",
                defaultValue: root.launcherIconDefault,
                options: [
                    { id: root.launcherIconDefault, label: qsTr("Default (apps)") },
                    { id: root.launcherIconDistro, label: qsTr("Distribution logo") },
                    { id: root.launcherIconCustom, label: qsTr("Custom icon") }
                ],
                label: qsTr("Launcher icon"),
                description: qsTr("Chooses the icon shown on the bar launcher button."),
                group: "launcher",
                order: 100
            },
            "launcherCustomIcon": {
                type: "string",
                defaultValue: "",
                placeholder: qsTr("Icon name or /path/to/icon.svg"),
                label: qsTr("Custom launcher icon"),
                description: qsTr("Icon theme name or absolute file path. Used when Launcher icon is set to Custom."),
                group: "launcher",
                order: 110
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
    readonly property string clockFormat: SettingsService.value("bar", "clockFormat") ?? root.clockFormat12h
    readonly property bool clockTabularNumbers: SettingsService.value("bar", "clockTabularNumbers") ?? false
    readonly property bool clockShowSeconds: SettingsService.value("bar", "clockShowSeconds") ?? false
    readonly property bool clockShowDate: SettingsService.value("bar", "clockShowDate") ?? true
    readonly property string clockDateOrder: SettingsService.value("bar", "clockDateOrder") ?? root.dateOrderDayMonth
    readonly property bool clockShowWeekday: SettingsService.value("bar", "clockShowWeekday") ?? true
    readonly property string clockWeekdayStyle: SettingsService.value("bar", "clockWeekdayStyle") ?? root.weekdayStyleShort
    readonly property bool clockShowDay: SettingsService.value("bar", "clockShowDay") ?? true
    readonly property bool clockShowMonth: SettingsService.value("bar", "clockShowMonth") ?? true
    readonly property string clockMonthStyle: SettingsService.value("bar", "clockMonthStyle") ?? root.monthStyleLong
    readonly property bool clockShowYear: SettingsService.value("bar", "clockShowYear") ?? false
    readonly property string clockDateSeparator: String(SettingsService.value("bar", "clockDateSeparator") ?? "   •   ")
    readonly property string launcherIcon: SettingsService.value("bar", "launcherIcon") ?? root.launcherIconDefault
    readonly property string launcherCustomIcon: String(SettingsService.value("bar", "launcherCustomIcon") ?? "").trim()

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
