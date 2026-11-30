pragma Singleton
import QtQuick
import qs.platform.theme

/*
 * Material 3 color-role theme singleton.
 */
QtObject {
    id: theme

    // Scheme selection. ThemeController resolves the configured appearance
    // mode (including scheduled and follow-system behavior) into a scheme.
    readonly property bool darkMode: ThemeController.darkMode
    // Common Material 3 state opacities.
    readonly property real stateHoverOpacity: 0.08
    readonly property real stateFocusOpacity: 0.1
    readonly property real statePressedOpacity: 0.1
    readonly property real stateDraggedOpacity: 0.16
    readonly property real disabledContainerOpacity: 0.12
    readonly property real disabledContentOpacity: 0.38

    // ChromeOS-style panel edge treatment.
    readonly property int panelRadius: 16
    readonly property int panelBorderWidth: 1
    readonly property int panelInnerBorderInset: 1

    readonly property color panelOuterKeyline: darkMode ? Qt.rgba(0.0, 0.0, 0.0, 0.055) : Qt.rgba(0.0, 0.0, 0.0, 0.05)
    readonly property color panelInnerHighlight: darkMode ? Qt.rgba(1.0, 1.0, 1.0, 0.025) : Qt.rgba(1.0, 1.0, 1.0, 0.10)

    readonly property var fallbackLightScheme: ({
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
            "surfaceDim": "#d5dbd8",
            "surfaceBright": "#f4fbf8",
            "surfaceContainerLowest": "#ffffff",
            "surfaceContainerLow": "#eef5f2",
            "surfaceContainer": "#e9efed",
            "surfaceContainerHigh": "#e3eae7",
            "surfaceContainerHighest": "#dde4e1",
            "onSurface": "#161d1b",
            "onSurfaceVariant": "#3f4947",
            "surfaceVariant": "#bec9c6",
            "surfaceTint": "#006a60",
            "outline": "#6f7976",
            "outlineVariant": "#bec9c6",
            "inverseSurface": "#2b3230",
            "inverseOnSurface": "#ecf2ef",
            "inversePrimary": "#82d5c8",
            "scrim": "#000000",
            "shadow": "#000000"
        })
    readonly property var fallbackDarkScheme: ({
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

    property var generatedLightScheme: null
    property var generatedDarkScheme: null

    readonly property var lightScheme: generatedLightScheme ?? fallbackLightScheme
    readonly property var darkScheme: generatedDarkScheme ?? fallbackDarkScheme

    // Active semantic roles
    readonly property var scheme: darkMode ? darkScheme : lightScheme

    // Semantic surface tokens. Call sites should prefer these over raw M3
    // roles so the shell's surface hierarchy can be retuned in one place.
    readonly property color barSurface: theme.scheme.surface
    readonly property color panelSurface: theme.scheme.surfaceContainer
    readonly property color cardSurface: theme.scheme.surfaceContainerHigh
    readonly property color fieldSurface: theme.scheme.surfaceContainerHighest
    readonly property color pillRest: theme.scheme.surfaceContainer
    readonly property color pillRaised: theme.scheme.surfaceContainerHigh
    readonly property color subtext: theme.scheme.onSurfaceVariant

    // Widget accent style. Giving each bar module its own accent keeps the bar
    // from reading as one repeated selection color.
    readonly property string widgetAccentMuted: "muted"
    readonly property string widgetAccentCategorized: "categorized"
    readonly property string widgetAccentSoft: "soft"
    readonly property string widgetAccentStyle: AppearanceSettings.widgetAccentStyle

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

    // Fill and content colors for an active widget. Muted keeps the previous
    // single secondary-container look; Categorized uses the accent itself;
    // Soft uses the matching container role.
    function accentFill(name) {
        if (theme.widgetAccentStyle === theme.widgetAccentMuted)
            return theme.scheme.secondaryContainer;

        const role = theme.accentRoleFor(name);
        if (theme.widgetAccentStyle === theme.widgetAccentSoft)
            return theme.scheme[role + "Container"];
        return theme.scheme[role];
    }

    function accentContent(name) {
        if (theme.widgetAccentStyle === theme.widgetAccentMuted)
            return theme.scheme.onSecondaryContainer;

        const role = theme.accentRoleFor(name);
        const suffix = theme.widgetAccentStyle === theme.widgetAccentSoft ? "Container" : "";
        const capitalized = role.charAt(0).toUpperCase() + role.slice(1);
        return theme.scheme["on" + capitalized + suffix];
    }

    function setGeneratedSchemes(light, dark) {
        generatedLightScheme = light;
        generatedDarkScheme = dark;
    }

    // Creates a Material state-layer color from an existing role.
    function stateLayer(colorRole, opacity) {
        return Qt.rgba(colorRole.r, colorRole.g, colorRole.b, opacity);
    }
}
