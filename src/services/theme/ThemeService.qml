pragma Singleton

import QtQuick
import QtQuick.Controls
import qs.src.core.settings
import "AppearanceSchedule.js" as Schedule

// Resolves the appearance setting into a scheme and owns the palette roles.
// Matugen integration will replace the fallback roles with generated ones.
QtObject {
    id: root

    readonly property string mode: SettingsStore.value("appearance", "mode") ?? "dark"
    readonly property bool systemPrefersDark: Application.styleHints.colorScheme !== Qt.ColorScheme.Light
    readonly property bool systemPreferenceAvailable: Application.styleHints.colorScheme !== Qt.ColorScheme.Unknown

    property string notice: ""
    property int scheduleGeneration: 0
    readonly property var schedule: Schedule.resolve(
        root.secondsSinceMidnight,
        SettingsStore.value("appearance", "lightStart"),
        SettingsStore.value("appearance", "darkStart"))

    readonly property int secondsSinceMidnight: {
        root.scheduleGeneration;
        const now = new Date();
        return now.getHours() * 3600 + now.getMinutes() * 60 + now.getSeconds();
    }

    readonly property bool darkMode: {
        switch (root.mode) {
        case "light": return false;
        case "system": return root.systemPrefersDark;
        case "scheduled": return root.schedule.dark;
        default: return true;
        }
    }

    property var lightRoles: ({
        "primary": "#006a60",
        "onPrimary": "#ffffff",
        "primaryContainer": "#9ef2e4",
        "onPrimaryContainer": "#00201c",
        "primaryFixed": "#9ef2e4",
        "primaryFixedDim": "#82d5c8",
        "onPrimaryFixed": "#00201c",
        "onPrimaryFixedVariant": "#005048",
        "secondary": "#4a635e",
        "onSecondary": "#ffffff",
        "secondaryContainer": "#cce8e2",
        "onSecondaryContainer": "#06201c",
        "secondaryFixed": "#cce8e2",
        "secondaryFixedDim": "#b1ccc6",
        "onSecondaryFixed": "#06201c",
        "onSecondaryFixedVariant": "#334b47",
        "tertiary": "#446179",
        "onTertiary": "#ffffff",
        "tertiaryContainer": "#cce5ff",
        "onTertiaryContainer": "#001e2f",
        "tertiaryFixed": "#cce5ff",
        "tertiaryFixedDim": "#adcae6",
        "onTertiaryFixed": "#001e2f",
        "onTertiaryFixedVariant": "#2d4961",
        "error": "#ba1a1a",
        "onError": "#ffffff",
        "errorContainer": "#ffdad6",
        "onErrorContainer": "#410002",
        "surface": "#f4fbf8",
        "surfaceContainerLow": "#eef5f2",
        "surfaceContainer": "#e9efed",
        "surfaceContainerHigh": "#e3eae7",
        "surfaceContainerHighest": "#dde4e1",
        "onSurface": "#161d1b",
        "onSurfaceVariant": "#3f4947",
        "outline": "#6f7976",
        "outlineVariant": "#bec9c6",
        "inverseSurface": "#2b3230",
        "inverseOnSurface": "#ecf2ef",
        "inversePrimary": "#82d5c8"
    })

    property var darkRoles: ({
        "primary": "#82d5c8",
        "onPrimary": "#003731",
        "primaryContainer": "#005048",
        "onPrimaryContainer": "#9ef2e4",
        "primaryFixed": "#9ef2e4",
        "primaryFixedDim": "#82d5c8",
        "onPrimaryFixed": "#00201c",
        "onPrimaryFixedVariant": "#005048",
        "secondary": "#b1ccc6",
        "onSecondary": "#1c3531",
        "secondaryContainer": "#334b47",
        "onSecondaryContainer": "#cce8e2",
        "secondaryFixed": "#cce8e2",
        "secondaryFixedDim": "#b1ccc6",
        "onSecondaryFixed": "#06201c",
        "onSecondaryFixedVariant": "#334b47",
        "tertiary": "#adcae6",
        "onTertiary": "#153349",
        "tertiaryContainer": "#2d4961",
        "onTertiaryContainer": "#cce5ff",
        "tertiaryFixed": "#cce5ff",
        "tertiaryFixedDim": "#adcae6",
        "onTertiaryFixed": "#001e2f",
        "onTertiaryFixedVariant": "#2d4961",
        "error": "#ffb4ab",
        "onError": "#690005",
        "errorContainer": "#93000a",
        "onErrorContainer": "#ffdad6",
        "surface": "#0e1513",
        "surfaceContainerLow": "#161d1c",
        "surfaceContainer": "#1a2120",
        "surfaceContainerHigh": "#252b2a",
        "surfaceContainerHighest": "#303635",
        "onSurface": "#dde4e1",
        "onSurfaceVariant": "#bec9c6",
        "outline": "#899390",
        "outlineVariant": "#3f4947",
        "inverseSurface": "#dde4e1",
        "inverseOnSurface": "#2b3230",
        "inversePrimary": "#006a60"
    })

    function setGeneratedSchemes(light, dark) {
        if (light && dark) {
            root.lightRoles = light;
            root.darkRoles = dark;
        }
    }

    function refreshSchedule() {
        if (root.mode !== "scheduled") {
            scheduleTimer.stop();
            return;
        }
        scheduleTimer.interval = Math.max(1, Math.min(root.schedule.delaySeconds, 2147483)) * 1000;
        scheduleTimer.restart();
    }

    onModeChanged: root.refreshSchedule()
    onScheduleGenerationChanged: root.refreshSchedule()
    onSystemPrefersDarkChanged: {
        if (root.mode === "system")
            root.scheduleGeneration += 1;
    }

    Component.onCompleted: root.refreshSchedule()

    property Timer scheduleTimer: Timer {
        repeat: false
        onTriggered: root.scheduleGeneration += 1
    }

    property Connections styleHintConnections: Connections {
        target: Application.styleHints
        function onColorSchemeChanged() {
            if (root.mode === "system")
                root.scheduleGeneration += 1;
        }
    }
}
