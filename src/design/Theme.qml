pragma Singleton

import QtQuick
import qs.src.core.settings
import qs.src.services.theme

// Semantic design tokens. This is the only place UI code should read colors
// from.
//
// Colors are exposed as a plain JS map rather than typed QML properties
// because QML reserves names beginning with `on` for signal handlers. Typed
// properties such as `onSurface` silently resolve to black. The map keeps the
// original Material role names working (`Theme.colors.onSurface`).
QtObject {
    id: theme

    readonly property bool darkMode: ThemeService.darkMode

    readonly property var fallbackRoles: ({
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
            "surfaceDim": "#0e1513",
            "surfaceBright": "#343b39",
            "surfaceContainerLowest": "#090f0e",
            "surfaceContainerLow": "#161d1c",
            "surfaceContainer": "#1a2120",
            "surfaceContainerHigh": "#252b2a",
            "surfaceContainerHighest": "#303635",
            "onSurface": "#dde4e1",
            "onSurfaceVariant": "#bec9c6",
            "surfaceVariant": "#3f4947",
            "surfaceTint": "#82d5c8",
            "outline": "#899390",
            "outlineVariant": "#3f4947",
            "inverseSurface": "#dde4e1",
            "inverseOnSurface": "#2b3230",
            "inversePrimary": "#006a60",
            "scrim": "#000000",
            "shadow": "#000000"
        })

    function buildScheme(roles): var {
        return Object.assign({}, theme.fallbackRoles, roles ?? ({}));
    }

    readonly property var light: theme.buildScheme(ThemeService.lightRoles)
    readonly property var dark: theme.buildScheme(ThemeService.darkRoles)
    readonly property var colors: theme.darkMode ? theme.dark : theme.light
    readonly property var scheme: theme.colors

    // Surface hierarchy.
    readonly property color barSurface: theme.colors.surface
    readonly property color panelSurface: theme.colors.surfaceContainer
    readonly property color cardSurface: theme.colors.surfaceContainerHigh
    readonly property color fieldSurface: theme.colors.surfaceContainerHighest
    readonly property color pillRest: theme.colors.surfaceContainer
    readonly property color pillRaised: theme.colors.surfaceContainerHigh
    readonly property color subtext: theme.colors.onSurfaceVariant

    // ChromeOS-style panel edge treatment used by the ported surfaces.
    readonly property int panelRadius: 16
    readonly property int panelBorderWidth: 1
    readonly property int panelInnerBorderInset: 1
    readonly property color panelOuterKeyline: theme.darkMode
        ? Qt.rgba(0.0, 0.0, 0.0, 0.055)
        : Qt.rgba(0.0, 0.0, 0.0, 0.05)
    readonly property color panelInnerHighlight: theme.darkMode
        ? Qt.rgba(1.0, 1.0, 1.0, 0.025)
        : Qt.rgba(1.0, 1.0, 1.0, 0.10)

    // State layers (M3).
    readonly property real stateHoverOpacity: 0.08
    readonly property real stateFocusOpacity: 0.10
    readonly property real statePressedOpacity: 0.10
    readonly property real stateDraggedOpacity: 0.16
    readonly property real disabledContainerOpacity: 0.12
    readonly property real disabledContentOpacity: 0.38

    // Widget accent style. Giving each bar module its own accent keeps the bar
    // from reading as one repeated selection color.
    readonly property string widgetAccentMuted: "muted"
    readonly property string widgetAccentCategorized: "categorized"
    readonly property string widgetAccentSoft: "soft"
    readonly property string widgetAccentStyle: SettingsStore.value("appearance", "widgetAccentStyle") ?? theme.widgetAccentCategorized

    readonly property var widgetAccentRoles: ({
            "launcher": "primary",
            "wallpaper": "secondary",
            "clipboard": "tertiary",
            "clock": "secondary",
            "media": "tertiary",
            "notifications": "tertiary",
            "status": "primary",
            "workspaces": "primary",
            "windows": "tertiary"
        })

    function accentRoleFor(name) {
        return theme.widgetAccentRoles[String(name)] ?? "primary";
    }

    function accentFill(name) {
        if (theme.widgetAccentStyle === theme.widgetAccentMuted)
            return theme.colors.secondaryContainer;

        const role = theme.accentRoleFor(name);
        if (theme.widgetAccentStyle === theme.widgetAccentSoft)
            return theme.colors[role + "Container"];
        return theme.colors[role];
    }

    function accentContent(name) {
        if (theme.widgetAccentStyle === theme.widgetAccentMuted)
            return theme.colors.onSecondaryContainer;

        const role = theme.accentRoleFor(name);
        const suffix = theme.widgetAccentStyle === theme.widgetAccentSoft ? "Container" : "";
        const capitalized = role.charAt(0).toUpperCase() + role.slice(1);
        return theme.colors["on" + capitalized + suffix];
    }

    function stateLayer(colorRole: color, opacity: real): color {
        return Qt.rgba(colorRole.r, colorRole.g, colorRole.b, opacity);
    }
}
