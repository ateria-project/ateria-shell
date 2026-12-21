import QtQuick
import qs.src.design
import qs.src.design.components

// In-surface context menu. It deliberately is not a popup window: the home
// surface already owns pointer input, so drawing the menu here keeps clicks,
// dismissal and keyboard focus under one roof.
Item {
    id: root

    property var entries: []
    readonly property bool opened: menuSurface.visible
    property real menuX: 0
    property real menuY: 0
    property int highlightedIndex: -1
    property bool presented: false
    property int openGeneration: 0

    signal closed()

    function openAt(px, py, items): void {
        const source = items ?? [];
        const normalized = [];
        for (const item of source) {
            if (!item)
                continue;
            // M3MenuItem treats a missing `enabled` as false; plain action
            // objects should be enabled unless they say otherwise.
            normalized.push(item.enabled === undefined
                ? Object.assign({ enabled: true }, item)
                : item);
        }
        root.entries = normalized;
        root.highlightedIndex = -1;
        root.menuX = Number(px) || 0;
        root.menuY = Number(py) || 0;

        // Same enter/exit choreography as the tray menu: mount hidden, then
        // animate opacity and a small scale from the anchor corner.
        closeTimer.stop();
        root.presented = false;
        menuSurface.visible = true;
        const generation = ++root.openGeneration;
        Qt.callLater(() => {
            if (generation !== root.openGeneration || !menuSurface.visible)
                return;
            root.presented = true;
            menuScope.forceActiveFocus();
        });
    }

    function close(): void {
        if (!menuSurface.visible)
            return;
        root.openGeneration += 1;
        root.presented = false;
        root.highlightedIndex = -1;
        closeTimer.restart();
        root.closed();
    }

    Timer {
        id: closeTimer

        interval: Motion.durationShort
        onTriggered: {
            if (!root.presented)
                menuSurface.visible = false;
        }
    }

    function moveHighlight(step): void {
        const count = root.entries.length;
        if (count === 0)
            return;
        let index = root.highlightedIndex;
        for (let tries = 0; tries < count; ++tries) {
            index = (index + step + count) % count;
            if (!root.entries[index].isSeparator) {
                root.highlightedIndex = index;
                return;
            }
        }
    }

    function activate(index): void {
        const entry = root.entries[index];
        if (!entry || entry.isSeparator || typeof entry.triggered !== "function")
            return;
        root.close();
        entry.triggered();
    }

    anchors.fill: parent
    z: 500

    // Clicking anywhere outside the menu dismisses it. The catcher sits under
    // the menu surface, so clicks on entries never reach it.
    Rectangle {
        anchors.fill: parent
        visible: menuSurface.visible
        color: "transparent"

        TapHandler {
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onTapped: root.close()
        }
    }

    // The menu items live inside this scope so key events travel from the
    // highlighted entry back here. Focus itself stays on the scope: the
    // highlight is virtual, which keeps Enter/Space handling in one place.
    FocusScope {
        id: menuScope

        anchors.fill: parent
        focus: menuSurface.visible

        Keys.onPressed: event => {
            if (!menuSurface.visible)
                return;
            if (event.key === Qt.Key_Escape) {
                root.close();
                event.accepted = true;
                return;
            }
            if (root.entries.length === 0)
                return;
            if (event.key === Qt.Key_Down) {
                root.moveHighlight(1);
                event.accepted = true;
                return;
            }
            if (event.key === Qt.Key_Up) {
                root.moveHighlight(-1);
                event.accepted = true;
                return;
            }
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                    || event.key === Qt.Key_Space) {
                root.activate(root.highlightedIndex);
                event.accepted = true;
            }
        }

        M3Surface {
            id: menuSurface

            visible: false
            x: Math.max(Metrics.sm, Math.min(root.width - width - Metrics.sm, root.menuX))
            y: Math.max(Metrics.sm, Math.min(root.height - height - Metrics.sm, root.menuY))
            width: 240
            height: column.implicitHeight + 8
            radius: Metrics.radiusSm
            surfaceColor: Theme.colors.surfaceContainerHigh
            transformOrigin: root.flippedY
                ? (root.flippedX ? Item.BottomRight : Item.BottomLeft)
                : (root.flippedX ? Item.TopRight : Item.TopLeft)
            opacity: root.presented ? 1 : 0
            scale: root.presented ? 1 : 0.92

            readonly property bool flippedX: x > root.menuX + 1
            readonly property bool flippedY: y > root.menuY + 1

            Behavior on opacity {
                NumberAnimation { duration: Motion.durationShort; easing.type: Easing.OutCubic }
            }

            Behavior on scale {
                enabled: !Motion.reducedMotion
                NumberAnimation {
                    duration: Motion.durationExpressiveFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Motion.expressiveGentleSpatialCurve
                }
            }

            Column {
                id: column

                anchors.fill: parent
                anchors.margins: 4

                Repeater {
                    model: root.entries

                    delegate: Item {
                        required property var modelData
                        required property int index

                        width: column.width
                        height: entryButton.implicitHeight

                        Rectangle {
                            anchors.fill: parent
                            radius: Metrics.radiusSm
                            color: index === root.highlightedIndex
                                ? Theme.pillRest
                                : "transparent"
                        }

                        M3MenuItem {
                            id: entryButton

                            anchors.fill: parent
                            entry: modelData
                            onActivated: root.close()
                        }
                    }
                }
            }
        }
    }
}
