.pragma library

// Bar schema. Pure data: no UI, no imports. Keys and defaults match the
// original bar so the ported settings UI and widgets read the same values.
const schema = {
    layout: {
        type: "enum",
        default: "original",
        options: [
            { id: "original", label: "Original" },
            { id: "clockLeft", label: "Clock left, tasks centered" },
            { id: "tasksCenter", label: "Tasks left, clock right" },
            { id: "compact", label: "Compact" }
        ],
        label: "Bar layout",
        description: "Chooses how the launcher, taskbar, clock and status widgets are arranged.",
        group: "layout",
        order: 1
    },
    position: {
        type: "enum",
        default: "top",
        options: [
            { id: "top", label: "Top" },
            { id: "bottom", label: "Bottom" }
        ],
        label: "Bar position",
        description: "Places the bar along the top or bottom edge of the screen.",
        group: "bar",
        order: 5
    },
    combineWorkspacesAndWindows: {
        type: "bool",
        default: false,
        label: "Combine Workspaces and Windows",
        description: "Groups windows together with their workspace indicators on the taskbar.",
        group: "bar",
        order: 10
    },
    showWorkspaceNumbers: {
        type: "bool",
        default: true,
        label: "Show Workspace Numbers",
        description: "Shows the workspace number pills inside the grouped taskbar.",
        group: "bar",
        order: 15
    },
    showWorkspaceNumbersOnHover: {
        type: "bool",
        default: true,
        label: "Show Workspace Numbers on Hover",
        description: "Shows all workspace numbers while hovering over the workspace switcher.",
        group: "bar",
        order: 16
    },
    alwaysShowWorkspaceNumbers: {
        type: "bool",
        default: false,
        label: "Always Show Workspace Numbers",
        description: "Keeps every workspace number visible instead of only on hover.",
        group: "bar",
        order: 17
    },
    useAppIcons: {
        type: "bool",
        default: true,
        label: "Use App Icons",
        description: "Displays application icons instead of app initials in the window switcher.",
        group: "bar",
        order: 20
    },
    systemTrayExpanded: {
        type: "bool",
        default: false,
        label: "Expand System Tray",
        description: "Keeps the system tray expanded across shell restarts.",
        group: "bar",
        order: 25
    },
    showClockBackground: {
        type: "bool",
        default: false,
        label: "Show Clock Background",
        description: "Keeps a background pill behind the date and time.",
        group: "bar",
        order: 30
    },
    clockFormat: {
        type: "enum",
        default: "12h",
        options: [
            { id: "12h", label: "12-hour (AM/PM)" },
            { id: "24h", label: "24-hour" }
        ],
        label: "Time format",
        description: "Switches between 12-hour time with AM/PM and 24-hour time.",
        group: "clock",
        order: 40
    },
    clockTabularNumbers: {
        type: "bool",
        default: false,
        label: "Tabular numbers",
        description: "Uses fixed-width digits so the clock does not shift as the time changes.",
        group: "clock",
        order: 42
    },
    clockShowSeconds: {
        type: "bool",
        default: false,
        label: "Show seconds",
        description: "Adds seconds to the clock and updates it every second.",
        group: "clock",
        order: 45
    },
    clockShowDate: {
        type: "bool",
        default: true,
        label: "Show date",
        description: "Displays the date next to the time.",
        group: "clock",
        order: 50
    },
    clockDateOrder: {
        type: "enum",
        default: "dayMonth",
        options: [
            { id: "dayMonth", label: "Day month" },
            { id: "monthDay", label: "Month day" },
            { id: "yearMonthDay", label: "Year month day (ISO)" }
        ],
        label: "Date order",
        description: "Arranges the date parts.",
        group: "clock",
        order: 55
    },
    clockShowWeekday: {
        type: "bool",
        default: true,
        label: "Show weekday",
        description: "Includes the day of the week in the date.",
        group: "clock",
        order: 60
    },
    clockWeekdayStyle: {
        type: "enum",
        default: "short",
        options: [
            { id: "short", label: "Short (Mon)" },
            { id: "long", label: "Full (Monday)" }
        ],
        label: "Weekday style",
        description: "Uses either the abbreviated or full weekday name.",
        group: "clock",
        order: 65
    },
    clockShowDay: {
        type: "bool",
        default: true,
        label: "Show day",
        description: "Includes the day of the month in the date.",
        group: "clock",
        order: 70
    },
    clockShowMonth: {
        type: "bool",
        default: true,
        label: "Show month",
        description: "Includes the month in the date.",
        group: "clock",
        order: 75
    },
    clockMonthStyle: {
        type: "enum",
        default: "long",
        options: [
            { id: "long", label: "Full (November)" },
            { id: "short", label: "Short (Nov)" },
            { id: "numeric", label: "Numeric (11)" }
        ],
        label: "Month style",
        description: "Uses the full month name, an abbreviation, or a number.",
        group: "clock",
        order: 80
    },
    clockShowYear: {
        type: "bool",
        default: false,
        label: "Show year",
        description: "Includes the year in the date.",
        group: "clock",
        order: 85
    },
    clockDateSeparator: {
        type: "string",
        default: "   •   ",
        placeholder: "   •   ",
        label: "Date and time separator",
        description: "Text shown between the date and the time. Leave empty for a single space.",
        group: "clock",
        order: 90
    },
    launcherIcon: {
        type: "enum",
        default: "default",
        options: [
            { id: "default", label: "Default (apps)" },
            { id: "distro", label: "Distribution logo" },
            { id: "custom", label: "Custom icon" }
        ],
        label: "Launcher icon",
        description: "Chooses the icon shown on the bar launcher button.",
        group: "launcher",
        order: 100
    },
    launcherCustomIcon: {
        type: "string",
        default: "",
        placeholder: "Icon name or /path/to/icon.svg",
        label: "Custom launcher icon",
        description: "Icon theme name or absolute file path.",
        group: "launcher",
        order: 110
    }
};
