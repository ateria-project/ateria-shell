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

    // Palette styles map onto Matugen's scheme types. Tonal spot is Material's
    // muted default; the others keep more of the wallpaper's color in accents
    // and surface tints.
    readonly property string paletteTonalSpot: "tonalSpot"
    readonly property string paletteVibrant: "vibrant"
    readonly property string paletteContent: "content"
    readonly property string paletteExpressive: "expressive"
    readonly property string paletteFidelity: "fidelity"
    readonly property string paletteFruitSalad: "fruitSalad"

    // Widget accent styles. Muted keeps one selection color; Categorized gives
    // each bar module its own accent; Soft uses container-strength accents.
    readonly property string accentMuted: "muted"
    readonly property string accentCategorized: "categorized"
    readonly property string accentSoft: "soft"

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
            "paletteStyle": {
                type: "enum",
                defaultValue: root.paletteTonalSpot,
                options: [
                    { id: root.paletteTonalSpot, label: qsTr("Tonal spot") },
                    { id: root.paletteVibrant, label: qsTr("Vibrant") },
                    { id: root.paletteContent, label: qsTr("Content") },
                    { id: root.paletteExpressive, label: qsTr("Expressive") },
                    { id: root.paletteFidelity, label: qsTr("Fidelity") },
                    { id: root.paletteFruitSalad, label: qsTr("Fruit salad") }
                ],
                label: qsTr("Palette style"),
                description: qsTr("Sets how much of the wallpaper's color Matugen keeps. Tonal spot is calm and neutral, while Vibrant, Expressive and Fruit salad give active widgets and indicators bolder accents. Changing it regenerates the palette."),
                group: "appearance",
                order: 12
            },
            "widgetAccentStyle": {
                type: "enum",
                defaultValue: root.accentCategorized,
                options: [
                    { id: root.accentMuted, label: qsTr("Muted") },
                    { id: root.accentCategorized, label: qsTr("Categorized") },
                    { id: root.accentSoft, label: qsTr("Soft") }
                ],
                label: qsTr("Widget accents"),
                description: qsTr("Colors active bar widgets by role. Muted uses one neutral selection color; Categorized gives each widget a primary, secondary or tertiary accent; Soft uses the matching container colors instead of full-strength accents."),
                group: "appearance",
                order: 13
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
    readonly property string paletteStyle: SettingsService.value("appearance", "paletteStyle") ?? root.paletteTonalSpot
    readonly property string widgetAccentStyle: SettingsService.value("appearance", "widgetAccentStyle") ?? root.accentCategorized
    readonly property string lightStart: SettingsService.value("appearance", "lightStart") ?? root.defaultLightStart
    readonly property string darkStart: SettingsService.value("appearance", "darkStart") ?? root.defaultDarkStart
    readonly property bool reducedMotion: SettingsService.value("appearance", "reducedMotion") ?? false
    readonly property bool showExampleFeature: SettingsService.value("appearance", "showExampleFeature") ?? false

    // Resolves the friendly style id to the value Matugen expects for --type.
    readonly property string matugenSchemeType: {
        switch (root.paletteStyle) {
        case root.paletteVibrant:
            return "scheme-vibrant";
        case root.paletteContent:
            return "scheme-content";
        case root.paletteExpressive:
            return "scheme-expressive";
        case root.paletteFidelity:
            return "scheme-fidelity";
        case root.paletteFruitSalad:
            return "scheme-fruit-salad";
        default:
            return "scheme-tonal-spot";
        }
    }

    function setMode(value): bool {
        return SettingsService.setValue("appearance", "mode", value);
    }

    function setPaletteStyle(value): bool {
        return SettingsService.setValue("appearance", "paletteStyle", value);
    }

    function setWidgetAccentStyle(value): bool {
        return SettingsService.setValue("appearance", "widgetAccentStyle", value);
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
