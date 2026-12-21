pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design
import qs.src.design.components
import qs.src.features.home
import qs.src.services.home

// One placed widget: renders its registry content and owns the edit-mode
// gestures (move, resize, select, remove). Layout commits go through the
// surface, which delegates them to HomeService.
Item {
    id: host

    required property var home
    required property string widgetId
    required property string widgetType
    required property int cellX
    required property int cellY
    required property int cellW
    required property int cellH
    required property int stack

    // Config lives in the service rather than a ListModel role: empty JS
    // objects arrive as lists there and break the role's type.
    readonly property var widgetConfig: {
        const widget = HomeService.widgetById(host.widgetId);
        return widget ? widget.config : ({});
    }

    readonly property var definition: WidgetRegistry.find(host.widgetType)
    readonly property var cell: host.home.clampedCell(host.cellX, host.cellY, host.cellW, host.cellH)
    readonly property var targetRect: host.home.rectFor(host.cell.x, host.cell.y, host.cell.w, host.cell.h)
    readonly property bool editing: host.home.editing
    readonly property bool selected: host.home.selection === host.widgetId
    readonly property int minWidth: host.definition ? host.definition.minWidth : 1
    readonly property int minHeight: host.definition ? host.definition.minHeight : 1
    readonly property int maxWidth: host.definition ? host.definition.maxWidth : host.home.baseColumns
    readonly property int maxHeight: host.definition ? host.definition.maxHeight : host.home.baseRows

    property bool dragging: false
    property bool resizing: false
    property bool hovered: false
    property real dragX: 0
    property real dragY: 0
    property real resizeW: 0
    property real resizeH: 0
    property int resizeCellsW: 1
    property int resizeCellsH: 1

    // Edit chrome only appears on the widget being worked on; keeping every
    // card permanently badged would cover their content.
    readonly property bool chromeVisible: host.editing && (host.selected || host.hovered)

    function clamp(value, minimum, maximum): real {
        return Math.max(minimum, Math.min(maximum, value));
    }

    x: host.dragging ? host.dragX : host.targetRect.x
    y: host.dragging ? host.dragY : host.targetRect.y
    width: host.resizing ? host.resizeW : host.targetRect.width
    height: host.resizing ? host.resizeH : host.targetRect.height
    // Layout order is the stacking order; editing lifts a card so its chrome
    // stays reachable above anything it overlaps. The lift amounts live on the
    // home surface, which keeps its menus and sheets above every card.
    z: host.stack + (host.dragging || host.resizing
        ? host.home.draggedWidgetZ
        : (host.selected ? host.home.selectedWidgetZ : 0))
    scale: host.dragging ? 1.03 : 1

    Behavior on x {
        enabled: !host.dragging
        NumberAnimation { duration: Motion.durationShort; easing.type: Easing.OutCubic }
    }
    Behavior on y {
        enabled: !host.dragging
        NumberAnimation { duration: Motion.durationShort; easing.type: Easing.OutCubic }
    }
    Behavior on width {
        enabled: !host.resizing
        NumberAnimation { duration: Motion.durationShort; easing.type: Easing.OutCubic }
    }
    Behavior on height {
        enabled: !host.resizing
        NumberAnimation { duration: Motion.durationShort; easing.type: Easing.OutCubic }
    }
    Behavior on scale {
        NumberAnimation { duration: Motion.durationShort; easing.type: Easing.OutCubic }
    }

    // --- Content ------------------------------------------------------------

    Loader {
        id: contentLoader

        anchors.fill: parent
        sourceComponent: host.definition ? host.definition.content : missingComponent
    }

    Component {
        id: missingComponent

        MissingWidget {}
    }

    Binding {
        target: contentLoader.item
        property: "widgetId"
        value: host.widgetId
        when: contentLoader.item !== null
    }

    Binding {
        target: contentLoader.item
        property: "home"
        value: host.home
        when: contentLoader.item !== null
    }

    Binding {
        target: contentLoader.item
        property: "widgetConfig"
        value: host.widgetConfig
        when: contentLoader.item !== null
    }

    // Widget content must not fight the drag handlers while editing.
    Binding {
        target: contentLoader.item
        property: "enabled"
        value: !host.editing
        when: contentLoader.item !== null
    }

    // --- Edit chrome --------------------------------------------------------

    Rectangle {
        anchors.fill: parent
        visible: host.editing
        z: 200
        radius: Metrics.radiusLg + 3
        color: "transparent"
        antialiasing: true
        border.width: host.selected ? 2 : 1
        border.color: host.selected
            ? Theme.colors.primary
            : Qt.rgba(Theme.colors.outline.r, Theme.colors.outline.g, Theme.colors.outline.b, 0.55)
    }

    M3IconButton {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: Metrics.xs
        z: 201
        visible: host.chromeVisible
        buttonSize: 28
        iconSize: 16
        iconName: "close"
        style: M3Button.Filled
        accessibleLabel: qsTr("Remove widget")
        onClicked: host.home.requestRemove(host.widgetId)
    }

    Item {
        id: resizeHandle

        anchors.right: parent.right
        anchors.bottom: parent.bottom
        z: 201
        width: 32
        height: 32
        visible: host.chromeVisible

        M3Icon {
            anchors.centerIn: parent
            name: "open_in_full"
            size: 16
            color: Theme.colors.onSurfaceVariant
        }

        HoverHandler {
            cursorShape: Qt.SizeFDiagCursor
        }

        DragHandler {
            id: resizeHandler

            target: null
            acceptedButtons: Qt.LeftButton

            property real originWidth: 0
            property real originHeight: 0

            onActiveChanged: {
                if (active) {
                    originWidth = host.targetRect.width;
                    originHeight = host.targetRect.height;
                    resizeCellsW = host.cell.w;
                    resizeCellsH = host.cell.h;
                    host.resizeW = host.width;
                    host.resizeH = host.height;
                    host.resizing = true;
                    host.home.select(host.widgetId);
                } else if (host.resizing) {
                    host.home.commitResize(host.widgetId, resizeCellsW, resizeCellsH);
                    host.resizing = false;
                }
            }

            onTranslationChanged: {
                if (!active)
                    return;

                const point = centroid.scenePosition;
                const press = centroid.scenePressPosition;
                const rawWidth = originWidth + point.x - press.x;
                const rawHeight = originHeight + point.y - press.y;
                const maximumW = Math.min(host.maxWidth, host.home.baseColumns - host.cell.x);
                const maximumH = Math.min(host.maxHeight, host.home.baseRows - host.cell.y);

                resizeCellsW = Math.max(host.minWidth,
                    Math.min(maximumW, host.home.cellWidthFor(rawWidth, host.cell.x)));
                resizeCellsH = Math.max(host.minHeight,
                    Math.min(maximumH, host.home.cellHeightFor(rawHeight, host.cell.y)));

                const snapped = host.home.rectFor(host.cell.x, host.cell.y, resizeCellsW, resizeCellsH);
                host.resizeW = snapped.width;
                host.resizeH = snapped.height;
            }
        }
    }

    // --- Gestures -----------------------------------------------------------

    HoverHandler {
        cursorShape: host.editing ? Qt.OpenHandCursor : Qt.ArrowCursor
        onHoveredChanged: host.hovered = hovered
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton
        enabled: host.editing
        // Overlapping hosts can all receive the tap; only the topmost one
        // selects itself so the stack never changes under the pointer.
        onTapped: event => {
            const cell = host.home.hitCell(event.scenePosition.x, event.scenePosition.y);
            const hit = HomeService.widgetAt(host.home.outputName, cell.x, cell.y,
                host.home.selection);
            if (hit && hit.id === host.widgetId)
                host.home.select(host.widgetId);
        }
    }

    DragHandler {
        id: moveHandler

        target: null
        acceptedButtons: Qt.LeftButton
        enabled: host.editing && !host.resizing

        property point origin: Qt.point(0, 0)

        onActiveChanged: {
            if (active) {
                origin = Qt.point(host.x, host.y);
                host.dragX = host.x;
                host.dragY = host.y;
                host.dragging = true;
                host.home.select(host.widgetId);
            } else {
                host.home.commitMove(host.widgetId, host.home.cellFor(host.dragX, host.dragY));
                host.dragging = false;
                host.home.dragPreview = null;
            }
        }

        onTranslationChanged: {
            if (!active)
                return;

            const point = centroid.scenePosition;
            const press = centroid.scenePressPosition;
            host.dragX = host.clamp(origin.x + point.x - press.x, 0, host.home.width - host.width);
            host.dragY = host.clamp(origin.y + point.y - press.y, 0, host.home.height - host.height);
            host.home.dragPreview = host.home.previewPlacement(host.widgetId,
                host.home.cellFor(host.dragX, host.dragY));
        }
    }
}
