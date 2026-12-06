pragma Singleton

import QtQuick
import qs.src.core.settings

// Typed view of the bar namespace. Keys and defaults match the original bar.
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

    readonly property int height: 38
    readonly property string layoutOriginal: "original"
    readonly property string layoutClockLeft: "clockLeft"
    readonly property string layoutTasksCenter: "tasksCenter"
    readonly property string layoutCompact: "compact"
    readonly property string layout: SettingsStore.value("bar", "layout") ?? root.layoutOriginal
    readonly property string position: SettingsStore.value("bar", "position") ?? root.topPosition
    readonly property bool barAtBottom: root.position === root.bottomPosition
    readonly property bool combineWorkspacesAndWindows: SettingsStore.value("bar", "combineWorkspacesAndWindows") === true
    readonly property bool showWorkspaceNumbers: SettingsStore.value("bar", "showWorkspaceNumbers") !== false
    readonly property bool showWorkspaceNumbersOnHover: SettingsStore.value("bar", "showWorkspaceNumbersOnHover") !== false
    readonly property bool alwaysShowWorkspaceNumbers: SettingsStore.value("bar", "alwaysShowWorkspaceNumbers") === true
    readonly property bool useAppIcons: SettingsStore.value("bar", "useAppIcons") !== false
    readonly property bool systemTrayExpanded: SettingsStore.value("bar", "systemTrayExpanded") === true
    readonly property bool showClockBackground: SettingsStore.value("bar", "showClockBackground") === true
    readonly property string clockFormat: SettingsStore.value("bar", "clockFormat") ?? root.clockFormat12h
    readonly property bool clock24h: root.clockFormat === root.clockFormat24h
    readonly property bool clockTabularNumbers: SettingsStore.value("bar", "clockTabularNumbers") === true
    readonly property bool clockShowSeconds: SettingsStore.value("bar", "clockShowSeconds") === true
    readonly property bool clockShowDate: SettingsStore.value("bar", "clockShowDate") !== false
    readonly property string clockDateOrder: SettingsStore.value("bar", "clockDateOrder") ?? root.dateOrderDayMonth
    readonly property bool clockShowWeekday: SettingsStore.value("bar", "clockShowWeekday") !== false
    readonly property string clockWeekdayStyle: SettingsStore.value("bar", "clockWeekdayStyle") ?? root.weekdayStyleShort
    readonly property bool clockShowDay: SettingsStore.value("bar", "clockShowDay") !== false
    readonly property bool clockShowMonth: SettingsStore.value("bar", "clockShowMonth") !== false
    readonly property string clockMonthStyle: SettingsStore.value("bar", "clockMonthStyle") ?? root.monthStyleLong
    readonly property bool clockShowYear: SettingsStore.value("bar", "clockShowYear") === true
    readonly property string clockDateSeparator: String(SettingsStore.value("bar", "clockDateSeparator") ?? "   •   ")
    readonly property string launcherIcon: SettingsStore.value("bar", "launcherIcon") ?? root.launcherIconDefault
    readonly property string launcherCustomIcon: String(SettingsStore.value("bar", "launcherCustomIcon") ?? "").trim()

    function setLayout(value): bool { return SettingsStore.setValue("bar", "layout", value); }
    function setPosition(value): bool { return SettingsStore.setValue("bar", "position", value); }
    function setCombineWorkspacesAndWindows(value): bool { return SettingsStore.setValue("bar", "combineWorkspacesAndWindows", value); }
    function setShowWorkspaceNumbers(value): bool { return SettingsStore.setValue("bar", "showWorkspaceNumbers", value); }
    function setShowWorkspaceNumbersOnHover(value): bool { return SettingsStore.setValue("bar", "showWorkspaceNumbersOnHover", value); }
    function setAlwaysShowWorkspaceNumbers(value): bool { return SettingsStore.setValue("bar", "alwaysShowWorkspaceNumbers", value); }
    function setUseAppIcons(value): bool { return SettingsStore.setValue("bar", "useAppIcons", value); }
    function setSystemTrayExpanded(value): bool { return SettingsStore.setValue("bar", "systemTrayExpanded", value); }
    function setShowClockBackground(value): bool { return SettingsStore.setValue("bar", "showClockBackground", value); }
}
