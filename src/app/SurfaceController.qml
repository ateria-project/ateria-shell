pragma Singleton

import QtQuick
import Quickshell
import "PanelAnchor.js" as PanelAnchor

// Single source of truth for which surface is open and which screen owns it.
// Panels bind `open` to this; the bar and IPC call open/close/toggle.
Singleton {
    id: root

    readonly property var screens: Quickshell.screens
    readonly property var fallbackScreen: root.screens.length > 0 ? root.screens[0] : null

    property string active: ""
    property var activeScreen: null
    property var _surfaces: ({})

    // The bar records the widget under the pointer (or keyboard focus) here.
    // Each surface captures the trigger when it opens, so an exiting panel
    // keeps its position while another surface opens elsewhere.
    property var _anchors: ({})
    property real triggerAnchorX: -1
    property string triggerAnchorScreen: ""
    property string triggerAnchorSource: ""

    readonly property bool quickSettingsOpen: root.active === "quicksettings"
    readonly property bool launcherOpen: root.active === "launcher"
    readonly property bool calendarOpen: root.active === "calendar"
    readonly property bool notificationsOpen: root.active === "notifications"
    readonly property bool clipboardOpen: root.active === "clipboard"
    readonly property bool settingsOpen: root.active === "settings"
    readonly property bool weatherOpen: root.active === "weather"
    readonly property bool wallpaperOpen: root.active === "wallpaper"

    readonly property var quickSettingsScreen: root.screenFor("quicksettings")
    readonly property var launcherScreen: root.screenFor("launcher")
    readonly property var calendarScreen: root.screenFor("calendar")
    readonly property var notificationsScreen: root.screenFor("notifications")
    readonly property var clipboardScreen: root.screenFor("clipboard")
    readonly property var wallpaperScreen: root.screenFor("wallpaper")
    readonly property var weatherScreen: root.screenFor("weather")
    readonly property var settingsScreen: root.screenFor("settings")

    function preferredScreen(outputName: string): var {
        const name = String(outputName ?? "");
        if (name.length > 0) {
            const match = root.screens.find(screen => String(screen.name ?? "") === name);
            if (match)
                return match;
        }
        return root.activeScreen ?? root.fallbackScreen;
    }

    function screenFor(id: string): var {
        if (root.active === id && root.activeScreen)
            return root.activeScreen;
        return root._surfaces[id] ?? root.preferredScreen("");
    }

    function setTriggerAnchor(x: real, screenName: string, source: string): void {
        const value = Number(x);
        const name = String(screenName ?? "");
        const origin = String(source ?? "");
        if (!isFinite(value) || value < 0 || name.length === 0) {
            root.clearTriggerAnchor(origin);
            return;
        }
        root.triggerAnchorX = value;
        root.triggerAnchorScreen = name;
        root.triggerAnchorSource = origin;
    }

    function clearTriggerAnchor(source: string): void {
        // Hover and focus can both be active. Only clear the anchor when the
        // source that set it is the one going away.
        if (String(source ?? "") !== root.triggerAnchorSource)
            return;
        root.triggerAnchorX = -1;
        root.triggerAnchorScreen = "";
        root.triggerAnchorSource = "";
    }

    function triggerAnchorFor(screenName: string): real {
        if (root.triggerAnchorX < 0)
            return -1;
        return root.triggerAnchorScreen === String(screenName ?? "")
            ? root.triggerAnchorX : -1;
    }

    function anchorXFor(id: string): real {
        return Number(root._anchors[String(id)] ?? -1);
    }

    // Center the surface on its trigger, then clamp it to the screen. The
    // fallback is used when the surface was opened without a bar trigger.
    function anchoredX(anchorX, panelWidth, screenWidth, margin, fallbackX): real {
        return PanelAnchor.anchoredX(anchorX, panelWidth, screenWidth, margin, fallbackX);
    }

    // Only panels opened by a bar widget should anchor to it. Shortcuts and
    // other callers leave useTriggerAnchor unset, so they open at the
    // surface's default position instead of wherever the bar was last hovered
    // or focused (for example, a workspace cell).
    function open(id: string, screen, useTriggerAnchor): void {
        const target = screen ?? root.preferredScreen("");
        const targetName = String(target?.name ?? "");

        // Reassign the maps instead of mutating them. QML bindings cannot
        // observe added keys in a var object, so direct assignment leaves
        // panels bound to the screen or anchor they first opened with. Skip
        // the write when nothing changed so open panels do not re-evaluate.
        if (root._surfaces[id] !== target) {
            const next = Object.assign({}, root._surfaces);
            next[id] = target;
            root._surfaces = next;
        }

        const anchor = useTriggerAnchor === true ? root.triggerAnchorFor(targetName) : -1;
        if (Number(root._anchors[id] ?? -1) !== anchor) {
            const nextAnchors = Object.assign({}, root._anchors);
            nextAnchors[id] = anchor;
            root._anchors = nextAnchors;
        }

        root.activeScreen = target;
        root.active = id;
    }

    function close(id: string): void {
        if (root.active === id)
            root.active = "";
    }

    function toggle(id: string, screen, useTriggerAnchor): void {
        if (root.active === id)
            root.close(id);
        else
            root.open(id, screen, useTriggerAnchor);
    }

    function closeAll(): void {
        root.active = "";
    }
}
