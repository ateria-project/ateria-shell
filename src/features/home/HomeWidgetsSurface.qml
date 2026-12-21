pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.src.app
import qs.src.design
import qs.src.features.home
import qs.src.services.home
import qs.src.services.wallpaper

// The desktop home screen: a full-screen, normally click-through layer that
// hosts placed widgets. It is a separate surface from the wallpaper so the
// wallpaper can stay frozen while widgets update, and from the visualizer so
// each can reserve its own strip. Editing is Android-like: right-click the
// desktop, then drag, resize or remove cards on a visible grid.
PanelWindow {
    id: root

    readonly property string outputName: root.screen ? String(root.screen.name ?? "") : ""
    readonly property bool editing: HomeService.editingScreen === root.outputName
    readonly property bool geometryReady: root.width > 100 && root.height > 100

    // --- Grid geometry ------------------------------------------------------
    // Widgets always live on a fixed 48x36 base grid, so changing the snapping
    // resolution never moves anything. `gridColumns` controls how finely edits
    // snap: at 24 columns every second base cell is a target, at 48 every cell.
    readonly property int baseColumns: 48
    readonly property int baseRows: 36
    readonly property int snapColumns: HomeService.gridColumns
    readonly property int snapStep: Math.max(1,
        Math.min(root.baseColumns, Math.round(root.baseColumns / Math.max(1, root.snapColumns))))
    readonly property int snapRows: Math.max(1, Math.floor(root.baseRows / root.snapStep))
    readonly property int gridGap: Metrics.sm
    readonly property int gridMargin: Metrics.xl
    // The bar and the visualizer are separate layer surfaces, not grid
    // boundaries: widgets may sit under them if the user wants the whole
    // screen. Only the outer margin is reserved.
    readonly property int topInset: root.gridMargin
    readonly property int bottomInset: root.gridMargin
    readonly property real availableWidth: Math.max(0, root.width - root.gridMargin * 2)
    readonly property real availableHeight: Math.max(0, root.height - root.topInset - root.bottomInset)

    // The edit backdrop reuses the actual wallpaper source and blurs it
    // locally. Compositor background blur is not neutral (it shifts colors on
    // niri), so the blur stays under our control: blur plus dim, nothing else.
    readonly property string wallpaperSource: String(WallpaperService.source ?? "")
    readonly property bool wallpaperIsVideo: WallpaperService.isVideoSource(root.wallpaperSource)
    readonly property url backdropSource: {
        if (!root.wallpaperIsVideo)
            return WallpaperService.playbackSource();
        const entry = WallpaperService.entryFor(root.wallpaperSource);
        return entry !== null && entry.thumbnailStatus === "ready"
            ? String(entry.thumbnailSource ?? "")
            : "";
    }
    readonly property real cellWidth: Math.max(1,
        (root.availableWidth - (root.baseColumns - 1) * root.gridGap) / root.baseColumns)
    readonly property real cellHeight: Math.max(1,
        (root.availableHeight - (root.baseRows - 1) * root.gridGap) / root.baseRows)

    property string selection: ""
    property var dragPreview: null
    property var menuCell: null
    // Set while a widget hosts a text editor; the layer then accepts keyboard
    // on demand without keeping it forever.
    property bool textEditing: false

    function requestKeyboard(active): void {
        root.textEditing = active === true;
    }

    function clampedCell(x, y, w, h): var {
        const width = Math.max(1, Math.min(root.baseColumns, Math.round(Number(w) || 1)));
        const height = Math.max(1, Math.min(root.baseRows, Math.round(Number(h) || 1)));
        return {
            x: Math.max(0, Math.min(root.baseColumns - width, Math.round(Number(x) || 0))),
            y: Math.max(0, Math.min(root.baseRows - height, Math.round(Number(y) || 0))),
            w: width,
            h: height
        };
    }

    function rectFor(x, y, w, h): var {
        const cell = root.clampedCell(x, y, w, h);
        return {
            x: root.gridMargin + cell.x * (root.cellWidth + root.gridGap),
            y: root.topInset + cell.y * (root.cellHeight + root.gridGap),
            width: Math.max(0, cell.w * root.cellWidth + Math.max(0, cell.w - 1) * root.gridGap),
            height: Math.max(0, cell.h * root.cellHeight + Math.max(0, cell.h - 1) * root.gridGap)
        };
    }

    // Snap a raw base cell to the nearest placement target.
    function snapCell(value, limit): int {
        const clamped = Math.max(0, Math.min(limit, Math.round(Number(value) || 0)));
        return Math.max(0, Math.min(limit, Math.round(clamped / root.snapStep) * root.snapStep));
    }

    function cellFor(px, py): var {
        const column = Math.round((Number(px) - root.gridMargin) / (root.cellWidth + root.gridGap));
        const row = Math.round((Number(py) - root.topInset) / (root.cellHeight + root.gridGap));
        return {
            x: root.snapCell(column, root.baseColumns - 1),
            y: root.snapCell(row, root.baseRows - 1)
        };
    }

    // Raw cell under a point, without edit snapping or clamping. Hit tests
    // must match the widget's actual span, not the nearest drop target, and a
    // point outside the grid (negative cell) hits nothing.
    function hitCell(px, py): var {
        const column = Math.floor((Number(px) - root.gridMargin) / (root.cellWidth + root.gridGap));
        const row = Math.floor((Number(py) - root.topInset) / (root.cellHeight + root.gridGap));
        return {
            x: Number.isFinite(column) ? column : -1,
            y: Number.isFinite(row) ? row : -1
        };
    }

    function cellWidthFor(px, startCell): int {
        const span = Math.round((Number(px) + root.gridGap) / (root.cellWidth + root.gridGap));
        const snapped = Math.max(root.snapStep,
            Math.round(span / root.snapStep) * root.snapStep);
        return Math.max(1, Math.min(root.baseColumns - Math.max(0, startCell),
            Number.isFinite(span) ? snapped : 1));
    }

    function cellHeightFor(px, startCell): int {
        const span = Math.round((Number(px) + root.gridGap) / (root.cellHeight + root.gridGap));
        const snapped = Math.max(root.snapStep,
            Math.round(span / root.snapStep) * root.snapStep);
        return Math.max(1, Math.min(root.baseRows - Math.max(0, startCell),
            Number.isFinite(span) ? snapped : 1));
    }

    // --- Model mirror -------------------------------------------------------

    // The service owns a plain array; delegates live in a ListModel so a
    // commit updates positions in place instead of rebuilding every widget
    // (which would restart media playback and kill the drop animation).
    ListModel {
        id: widgetModel
    }

    function syncWidgets(): void {
        const wanted = HomeService.widgetsForScreen(root.outputName);
        const wantedIds = new Set(wanted.map(widget => widget.id));

        for (let index = widgetModel.count - 1; index >= 0; --index) {
            if (!wantedIds.has(String(widgetModel.get(index).widgetId)))
                widgetModel.remove(index);
        }

        // id -> row, extended on append so the sync stays linear.
        const indexById = new Map();
        for (let index = 0; index < widgetModel.count; ++index)
            indexById.set(String(widgetModel.get(index).widgetId), index);

        for (let position = 0; position < wanted.length; ++position) {
            const widget = wanted[position];
            const index = indexById.get(widget.id);
            if (index === undefined) {
                widgetModel.append({
                    widgetId: widget.id,
                    widgetType: widget.type,
                    cellX: widget.x,
                    cellY: widget.y,
                    cellW: widget.w,
                    cellH: widget.h,
                    stack: position
                });
                indexById.set(widget.id, widgetModel.count - 1);
                continue;
            }

            // Only touch roles that changed: every write re-evaluates the
            // delegate's geometry bindings.
            const current = widgetModel.get(index);
            if (current.cellX !== widget.x)
                widgetModel.setProperty(index, "cellX", widget.x);
            if (current.cellY !== widget.y)
                widgetModel.setProperty(index, "cellY", widget.y);
            if (current.cellW !== widget.w)
                widgetModel.setProperty(index, "cellW", widget.w);
            if (current.cellH !== widget.h)
                widgetModel.setProperty(index, "cellH", widget.h);
            if (current.stack !== position)
                widgetModel.setProperty(index, "stack", position);
        }
    }

    // --- Editing ------------------------------------------------------------

    function select(id): void {
        root.selection = String(id ?? "");
    }

    function requestRemove(id): void {
        HomeService.removeWidget(id);
        if (root.selection === id)
            root.selection = "";
    }

    function commitMove(id, cell): bool {
        return HomeService.moveWidget(id, cell, root.baseColumns, root.baseRows);
    }

    function commitResize(id, w, h): bool {
        const widget = HomeService.widgetById(id);
        const definition = widget ? WidgetRegistry.find(widget.type) : null;
        return HomeService.resizeWidget(id, { w: w, h: h },
            root.baseColumns, root.baseRows,
            definition ? definition.minSize : { w: 1, h: 1 },
            definition ? definition.maxSize : { w: root.baseColumns, h: root.baseRows });
    }

    function previewPlacement(id, cell): var {
        return HomeService.previewPlacement(id, cell, root.baseColumns, root.baseRows);
    }

    function resetWidgetSize(id): void {
        const widget = HomeService.widgetById(id);
        const definition = widget ? WidgetRegistry.find(widget.type) : null;
        if (!definition)
            return;
        HomeService.resizeWidget(id, definition.defaultSize,
            root.baseColumns, root.baseRows,
            definition.minSize, definition.maxSize);
    }

    function enterEditMode(): void {
        if (root.outputName.length === 0)
            return;
        HomeService.beginEdit(root.outputName);
        root.selection = "";
    }

    function exitEditMode(): void {
        HomeService.endEdit();
        root.selection = "";
        root.dragPreview = null;
        root.textEditing = false;
        picker.close();
        homeMenu.close();
    }

    // Opening the catalog always returns keyboard focus to the surface, so
    // arrow keys reach the picker even when the request came from a button.
    function openPicker(): void {
        homeMenu.close();
        if (!root.editing)
            root.enterEditMode();
        picker.open();
        Qt.callLater(() => content.forceActiveFocus());
    }

    function addWidget(type): void {
        const definition = WidgetRegistry.find(type);
        if (!definition)
            return;
        if (!root.editing)
            root.enterEditMode();
        const preferred = root.menuCell ?? { x: 0, y: 0 };
        const id = HomeService.addWidget(type, root.outputName, definition.defaultSize,
            root.baseColumns, root.baseRows, preferred);
        if (id.length > 0)
            root.selection = id;
        picker.close();
        Qt.callLater(() => content.forceActiveFocus());
    }

    function cycleSelection(step): void {
        const widgets = HomeService.widgetsForScreen(root.outputName);
        if (widgets.length === 0) {
            root.selection = "";
            return;
        }
        let index = widgets.findIndex(widget => widget.id === root.selection);
        index = (index + step + widgets.length) % widgets.length;
        root.selection = widgets[index].id;
    }

    function handleKey(event): void {
        if (!root.editing)
            return;

        if (picker.handleKey(event)) {
            event.accepted = true;
            return;
        }

        // The menu owns keys while it is open; it closes itself on Escape.
        if (homeMenu.opened)
            return;

        // The settings sheet owns its controls' keys; only Escape is ours.
        if (widgetSettings.opened) {
            if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                widgetSettings.close();
            }
            return;
        }

        if (event.key === Qt.Key_Escape) {
            event.accepted = true;
            if (picker.opened) {
                picker.close();
                return;
            }
            root.exitEditMode();
            return;
        }

        if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) {
            if (root.selection.length > 0) {
                event.accepted = true;
                root.requestRemove(root.selection);
            }
            return;
        }

        if (event.key === Qt.Key_Tab) {
            event.accepted = true;
            root.cycleSelection((event.modifiers & Qt.ShiftModifier) ? -1 : 1);
            return;
        }

        if (event.key === Qt.Key_N && !picker.opened) {
            event.accepted = true;
            homeMenu.close();
            root.openPicker();
            return;
        }

        // Standard context-menu key: works without a pointer, exactly like
        // right-clicking the selected widget (or the empty grid).
        if (event.key === Qt.Key_Menu
                || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) {
            event.accepted = true;
            const target = HomeService.widgetById(root.selection);
            if (target) {
                const targetRect = root.rectFor(target.x, target.y, target.w, target.h);
                root.openWidgetMenu(target.id, targetRect.x + targetRect.width / 2,
                    targetRect.y + targetRect.height / 2);
            } else {
                const center = root.rectFor(Math.floor(root.baseColumns / 2),
                    Math.floor(root.baseRows / 2), 1, 1);
                root.openEditMenu(center.x, center.y);
            }
            return;
        }

        const widget = HomeService.widgetById(root.selection);
        if (!widget)
            return;

        let dx = 0;
        let dy = 0;
        if (event.key === Qt.Key_Left)
            dx = -1;
        else if (event.key === Qt.Key_Right)
            dx = 1;
        else if (event.key === Qt.Key_Up)
            dy = -1;
        else if (event.key === Qt.Key_Down)
            dy = 1;
        else
            return;

        event.accepted = true;
        if (event.modifiers & Qt.ShiftModifier) {
            root.commitResize(widget.id, widget.w + dx, widget.h + dy);
        } else {
            root.commitMove(widget.id, { x: widget.x + dx, y: widget.y + dy });
        }
    }

    // --- Menus --------------------------------------------------------------

    function openHomeMenu(px, py): void {
        picker.close();
        root.menuCell = root.cellFor(px, py);
        homeMenu.openAt(px, py, [
            { text: qsTr("Add widget"), triggered: () => root.openPicker() },
            { text: qsTr("Edit widgets"), triggered: () => root.enterEditMode() },
            { isSeparator: true },
            { text: qsTr("Change wallpaper"), triggered: () => SurfaceController.open("wallpaper", root.screen) }
        ]);
    }

    function openEditMenu(px, py): void {
        picker.close();
        root.menuCell = root.cellFor(px, py);
        homeMenu.openAt(px, py, [
            { text: qsTr("Add widget"), triggered: () => root.openPicker() },
            { isSeparator: true },
            { text: qsTr("Done"), triggered: () => root.exitEditMode() }
        ]);
    }

    function openWidgetMenu(id, px, py): void {
        picker.close();
        root.select(id);
        const definition = WidgetRegistry.find(HomeService.widgetById(id)?.type ?? "");
        const entries = [];
        if (definition && definition.settings.length > 0)
            entries.push({ text: qsTr("Configure widget…"), triggered: () => root.openWidgetSettings(id) });
        entries.push({ text: qsTr("Reset size"), triggered: () => root.resetWidgetSize(id) });
        entries.push({ text: qsTr("Remove widget"), triggered: () => root.requestRemove(id) });
        homeMenu.openAt(px, py, entries);
    }

    function openWidgetSettings(id): void {
        homeMenu.close();
        widgetSettings.open(id);
    }

    // --- Surface ------------------------------------------------------------

    // Stacking scale shared by the widgets and the overlays. Widget hosts
    // stack by layout order, the edited card is lifted above the rest, and
    // the menus and sheets stay above the edited card. Keeping the whole
    // scale here means an overlay can never drift behind a widget again.
    readonly property int selectedWidgetZ: 10000
    readonly property int draggedWidgetZ: 20000
    readonly property int overlayZ: 30000

    color: "transparent"
    surfaceFormat.opaque: false
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.exclusiveZone: 0
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: root.editing
        ? WlrKeyboardFocus.Exclusive
        : (root.textEditing ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None)
    WlrLayershell.namespace: "ateria-shell-home"

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    Connections {
        target: HomeService

        function onWidgetsChanged(): void {
            root.syncWidgets();
        }

        function onAddRequested(type, screenName): void {
            if (screenName.length > 0 && screenName !== root.outputName)
                return;
            root.addWidget(type);
        }
    }

    onScreenChanged: root.syncWidgets()

    onEditingChanged: {
        if (!root.editing) {
            picker.close();
            homeMenu.close();
            widgetSettings.close();
            return;
        }
        HomeService.normalizeScreen(root.outputName, root.baseColumns, root.baseRows);
        Qt.callLater(() => content.forceActiveFocus());
    }

    Component.onCompleted: root.syncWidgets()

    Component.onDestruction: {
        if (root.editing)
            HomeService.endEdit();
    }

    Item {
        id: content

        anchors.fill: parent
        opacity: root.geometryReady ? 1 : 0
        focus: root.editing

        Keys.onPressed: event => root.handleKey(event)

        Behavior on opacity {
            NumberAnimation { duration: Motion.durationShort }
        }

        // Blurred wallpaper while editing, then a plain dim on top. No color
        // transform is applied: the blur averages, the scrim darkens. Clear
        // the decoded texture when not editing so idle desktops pay no VRAM.
        Image {
            id: backdrop

            anchors.fill: parent
            source: (root.editing || opacity > 0.01) ? root.backdropSource : ""
            sourceSize.width: Math.max(1, Math.round(parent.width * 0.5))
            sourceSize.height: Math.max(1, Math.round(parent.height * 0.5))
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            opacity: root.editing ? 1 : 0
            layer.enabled: backdrop.opacity > 0.01
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 0.85
                blurMax: 48
                autoPaddingEnabled: false
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.durationMedium
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.colors.scrim
            opacity: root.editing ? 0.22 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.durationMedium
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Grid dots only exist while editing; they make the snap targets
        // visible without adding anything to the normal desktop.
        Repeater {
            model: root.editing ? root.snapColumns * root.snapRows : 0

            delegate: Rectangle {
                required property int index

                readonly property var cellRect: root.rectFor(
                    (index % root.snapColumns) * root.snapStep,
                    Math.floor(index / root.snapColumns) * root.snapStep, 1, 1)

                x: cellRect.x + cellRect.width / 2 - width / 2
                y: cellRect.y + cellRect.height / 2 - height / 2
                width: 4
                height: 4
                radius: 2
                color: Theme.colors.onSurfaceVariant
                opacity: 0.28
            }
        }

        Repeater {
            model: widgetModel

            delegate: WidgetHost {
                home: root
            }
        }

        // Landing ghost while a card is dragged.
        Rectangle {
            readonly property var preview: root.dragPreview

            visible: preview !== null && root.editing
            x: preview ? preview.x : 0
            y: preview ? preview.y : 0
            width: preview ? preview.width : 0
            height: preview ? preview.height : 0
            z: 50
            radius: Metrics.radiusLg
            color: Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g,
                Theme.colors.primary.b, 0.16)
            border.width: 2
            border.color: Theme.colors.primary
        }

        TapHandler {
            acceptedButtons: Qt.RightButton

            onTapped: event => {
                const point = root.hitCell(event.position.x, event.position.y);
                // The selected widget is raised while editing, so it wins the
                // hit test over anything it overlaps.
                const hit = HomeService.widgetAt(root.outputName, point.x, point.y, root.selection);
                if (root.editing && hit)
                    root.openWidgetMenu(hit.id, event.position.x, event.position.y);
                else if (root.editing)
                    root.openEditMenu(event.position.x, event.position.y);
                else
                    root.openHomeMenu(event.position.x, event.position.y);
            }
        }

        TapHandler {
            acceptedButtons: Qt.LeftButton
            enabled: !homeMenu.opened

            onTapped: {
                if (root.editing)
                    root.selection = "";
            }
        }

        HomeContextMenu {
            id: homeMenu

            anchors.fill: parent
            z: root.overlayZ
            onClosed: {
                if (root.editing)
                    content.forceActiveFocus();
            }
        }

        WidgetSettingsSheet {
            id: widgetSettings

            anchors.fill: parent
            z: root.overlayZ
            onClosed: {
                if (root.editing)
                    content.forceActiveFocus();
            }
        }

        WidgetPicker {
            id: picker

            anchors.fill: parent
            z: root.overlayZ
            onWidgetChosen: type => root.addWidget(type)
            onDismissed: {
                picker.close();
                if (root.editing)
                    content.forceActiveFocus();
            }
        }
    }
}
