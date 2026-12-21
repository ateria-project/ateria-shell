pragma Singleton

import QtQuick
import qs.src.core.settings
import "HomeLayout.js" as Layout

// Widget layout state for the home screen. Instances are persisted in the
// settings store; this service owns every mutation so the desktop surfaces
// only render and request edits. Placement rules live in HomeLayout.js, which
// is pure and unit-tested separately.
QtObject {
    id: root

    readonly property bool enabled: SettingsStore.value("home", "enabled") !== false
    readonly property int gridColumns: {
        const value = Number(SettingsStore.value("home", "gridColumns") ?? 24);
        return Number.isFinite(value) ? Math.max(6, Math.min(48, Math.round(value))) : 24;
    }
    readonly property var widgets: Layout.sanitize(SettingsStore.value("home", "widgets") ?? [])

    // Card appearance for every ported widget. "solid" is end4's default
    // (opaque container); "translucent" washes the tint over the wallpaper.
    readonly property string solidCardStyle: "solid"
    readonly property string translucentCardStyle: "translucent"
    readonly property string cardStyle: String(SettingsStore.value("home", "cardStyle") ?? root.solidCardStyle)
    readonly property bool translucentCards: root.cardStyle === root.translucentCardStyle
    readonly property real cardOpacity: {
        const value = Number(SettingsStore.value("home", "cardOpacity") ?? 0.55);
        return Number.isFinite(value) ? Math.max(0.1, Math.min(1, value)) : 0.55;
    }

    // Only one screen edits at a time: the editing surface needs exclusive
    // keyboard focus. Not persisted - this is session state.
    property string editingScreen: ""

    property string lastError: ""
    property bool initialized: false

    // Surfaces listen for this and add the widget on their own screen. The
    // request carries the screen so a multi-monitor setup stays deterministic.
    signal addRequested(string type, string screen)

    function requestAdd(type, screenName): bool {
        if (!root.enabled)
            return false;
        root.addRequested(String(type ?? ""), String(screenName ?? ""));
        return true;
    }

    function initialize(): void {
        if (root.initialized)
            return;
        root.initialized = true;
        root.migrateDensity();
        const stored = SettingsStore.value("home", "widgets") ?? [];
        const clean = Layout.sanitize(stored);
        if (!Layout.layoutsEqual(stored, clean))
            root.commit(clean);
    }

    // One-time move to the fixed 48x36 base grid. Layouts written before it
    // used coarser cells; doubling spans keeps every widget at the same
    // physical position. The snap setting is intentionally untouched: it is
    // independent of the stored layout now.
    readonly property int baseDensity: 4

    function migrateDensity(): void {
        let density = Math.max(1, Number(SettingsStore.value("home", "gridDensity") ?? 1));
        if (density >= root.baseDensity)
            return;

        const stored = SettingsStore.value("home", "widgets") ?? [];
        if (stored.length > 0) {
            let next = root.widgets;
            while (density < root.baseDensity) {
                next = next.map(widget => ({
                    id: widget.id,
                    type: widget.type,
                    screen: widget.screen,
                    x: widget.x * 2,
                    y: widget.y * 2,
                    w: Math.max(1, widget.w * 2),
                    h: Math.max(1, widget.h * 2),
                    config: widget.config
                }));
                density *= 2;
            }
            root.commit(next);
        }
        SettingsStore.setValue("home", "gridDensity", root.baseDensity);
    }

    function commit(next): bool {
        if (!next)
            return false;
        if (!SettingsStore.setValue("home", "widgets", next)) {
            root.lastError = SettingsStore.lastError;
            return false;
        }
        root.lastError = "";
        return true;
    }

    function widgetsForScreen(screenName): var {
        return Layout.forScreen(root.widgets, String(screenName ?? ""));
    }

    function widgetById(id): var {
        const index = Layout.indexOfWidget(root.widgets, id);
        return index < 0 ? null : root.widgets[index];
    }

    // Widget under a grid cell on one screen, topmost first. Used by the home
    // surface to decide between the widget menu and the empty-area menu.
    function widgetAt(screenName, x, y, preferredId): var {
        return Layout.widgetAt(Layout.forScreen(root.widgets, String(screenName ?? "")),
            x, y, preferredId);
    }

    function newId(): string {
        let id = "";
        do {
            id = "w" + Date.now().toString(36) + Math.random().toString(36).slice(2, 6);
        } while (Layout.indexOfWidget(root.widgets, id) >= 0);
        return id;
    }

    // Returns the new widget id, or an empty string when the screen is full.
    function addWidget(type, screenName, size, columns, rows, preferred): string {
        const id = root.newId();
        const widget = {
            id: id,
            type: String(type ?? ""),
            screen: String(screenName ?? ""),
            x: Math.round(Number(preferred?.x ?? 0)),
            y: Math.round(Number(preferred?.y ?? 0)),
            w: Math.max(1, Math.round(Number(size?.w ?? 3))),
            h: Math.max(1, Math.round(Number(size?.h ?? 2))),
            config: {}
        };
        return root.commit(Layout.addWidget(root.widgets, widget, columns, rows)) ? id : "";
    }

    function removeWidget(id): bool {
        return root.commit(Layout.removeWidget(root.widgets, id));
    }

    // Moving or resizing raises the widget to the top of the stack, like
    // grabbing a card on a desk.
    function moveWidget(id, target, columns, rows): bool {
        const placed = Layout.placeWidget(root.widgets, id, target, columns, rows);
        return root.commit(placed ? Layout.raiseWidget(placed, id) : null);
    }

    // Where a widget would land if dropped now; used by the drag ghost.
    function previewPlacement(id, target, columns, rows): var {
        return Layout.previewPlacement(root.widgets, id, target, columns, rows);
    }

    function resizeWidget(id, size, columns, rows, minSize, maxSize): bool {
        const resized = Layout.resizeWidget(root.widgets, id, size, columns, rows, minSize, maxSize);
        return root.commit(resized ? Layout.raiseWidget(resized, id) : null);
    }

    function setWidgetConfig(id, key, value): bool {
        const index = Layout.indexOfWidget(root.widgets, id);
        if (index < 0)
            return false;
        const next = root.widgets.slice();
        const config = Object.assign({}, next[index].config ?? {});
        config[String(key)] = String(value);
        next[index] = Object.assign({}, next[index], { config: config });
        return root.commit(next);
    }

    function clearWidgetConfig(id, key): bool {
        const index = Layout.indexOfWidget(root.widgets, id);
        if (index < 0)
            return false;
        const next = root.widgets.slice();
        const config = Object.assign({}, next[index].config ?? {});
        delete config[String(key)];
        next[index] = Object.assign({}, next[index], { config: config });
        return root.commit(next);
    }

    // Entering edit mode clamps that screen into the current grid once, so a
    // resolution change can never leave widgets outside the editable area.
    function beginEdit(screenName): void {
        const name = String(screenName ?? "");
        if (name.length === 0)
            return;
        root.editingScreen = name;
    }

    function normalizeScreen(screenName, columns, rows): bool {
        const name = String(screenName ?? "");
        if (name.length === 0)
            return false;

        const current = Layout.forScreen(root.widgets, name);
        const normalized = Layout.normalize(current, columns, rows);
        if (Layout.layoutsEqual(current, normalized))
            return false;

        const others = root.widgets.filter(widget => String(widget.screen) !== name);
        return root.commit(others.concat(normalized));
    }

    function endEdit(): void {
        root.editingScreen = "";
    }

    function resetScreen(screenName): bool {
        return root.commit(root.widgets.filter(widget =>
            String(widget.screen) !== String(screenName ?? "")));
    }

    // Snap resolution is independent of the stored layout: 48 targets every
    // base cell, 24 every second one, and so on.
    function setSnapColumns(columns): bool {
        const value = Math.max(6, Math.min(48, Math.round(Number(columns) || 24)));
        return SettingsStore.setValue("home", "gridColumns", value);
    }

    function setCardStyle(style): bool {
        const value = String(style ?? "");
        if (value !== root.solidCardStyle && value !== root.translucentCardStyle)
            return false;
        return SettingsStore.setValue("home", "cardStyle", value);
    }

    function setCardOpacity(opacity): bool {
        const value = Number(opacity);
        if (!Number.isFinite(value))
            return false;
        return SettingsStore.setValue("home", "cardOpacity",
            Math.max(0.1, Math.min(1, value)));
    }

    function clearAll(): bool {
        return root.commit([]);
    }
}
