.pragma library

const widgetOrder = [
    "launcher", "wallpaper", "tasks", "clockWeather",
    "media", "tray", "notifications", "status"
];

const presets = {
    original: {
        left: ["launcher", "wallpaper", "tasks"],
        center: ["clockWeather"],
        right: ["tray", "media", "notifications", "status"]
    },
    clockLeft: {
        left: ["launcher", "wallpaper", "clockWeather"],
        center: ["tasks"],
        right: ["tray", "media", "notifications", "status"]
    },
    // The id is retained for settings compatibility; tasks now stay left.
    tasksCenter: {
        left: ["launcher", "wallpaper", "tasks"],
        center: [],
        right: ["clockWeather", "tray", "media", "notifications", "status"]
    },
    compact: {
        left: ["launcher", "wallpaper", "tasks", "clockWeather"],
        center: [],
        right: ["tray", "media", "notifications", "status"]
    }
};

function resolve(id) {
    return presets[String(id ?? "")] ?? presets.original;
}

function zoneFor(layout, widgetId) {
    for (const zone of ["left", "center", "right"]) {
        if ((layout[zone] ?? []).includes(widgetId))
            return zone;
    }
    return "";
}
