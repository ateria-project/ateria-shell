pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import Quickshell
import qs.src.design.components
import qs.src.design
import "components"

PopupWindow {
    id: root

    required property Item anchorItem

    // The menu opens away from the bar: below it when the bar is on top and
    // above it when the bar is on the bottom.
    property bool opensBelow: true

    property var menuHandle: null
    property bool openPending: false
    property bool presented: false
    property int openGeneration: 0
    property bool pageReleasePending: false

    readonly property int menuWidth: 208
    readonly property int menuPadding: Metrics.spacingXs
    readonly property int maximumHeight: root.screen ? Math.min(480, Math.max(128, root.screen.height - 64)) : 480
    readonly property real pageHeight: menuStack.currentItem ? menuStack.currentItem.implicitHeight : 1

    function toggleMenu(menuHandle): void {
        if (root.menuHandle === menuHandle && (root.visible || root.openPending)) {
            root.closeMenu();
            return;
        }

        root.openMenu(menuHandle);
    }

    function openMenu(menuHandle): void {
        if (menuHandle === null || menuHandle === undefined)
            return;

        const generation = ++root.openGeneration;
        root.openPending = true;
        root.menuHandle = menuHandle;

        menuStack.clear(M3PageStack.Immediate);
        menuStack.push(menuPageComponent, {
            initialMenuHandle: menuHandle,
            submenu: false,
            title: ""
        }, M3PageStack.Immediate);

        closeTimer.stop();

        Qt.callLater(() => {
            if (generation !== root.openGeneration || !root.openPending || menuStack.depth === 0)
                return;

            root.anchor.updateAnchor();
            root.presented = false;
            root.visible = true;
            root.openPending = false;

            // Let the first frame settle before starting the enter transition.
            Qt.callLater(() => {
                if (generation === root.openGeneration && root.visible && !root.openPending)
                    root.presented = true;
            });
        });
    }

    function releasePagesLater(): void {
        if (root.pageReleasePending)
            return;

        root.pageReleasePending = true;
        Qt.callLater(() => {
            root.pageReleasePending = false;
            if (!root.visible && !root.openPending)
                menuStack.clear(M3PageStack.Immediate);
        });
    }

    function closeMenu(): void {
        if (!root.visible && !root.openPending && menuStack.depth === 0)
            return;

        ++root.openGeneration;
        root.openPending = false;
        root.presented = false;
        closeTimer.restart();
    }

    function pushSubmenu(entry, parentPage): void {
        menuStack.push(menuPageComponent, {
            initialMenuHandle: null,
            parentPage: parentPage,
            entryKey: parentPage.keyForEntry(entry),
            entryOccurrence: parentPage.occurrenceForEntry(entry),
            submenu: true,
            title: String(entry.text || qsTr("Menu"))
        }, M3PageStack.Immediate);
    }

    function activateEntry(entry, page): void {
        if (!entry.enabled || entry.isSeparator)
            return;

        if (entry.hasChildren) {
            root.pushSubmenu(entry, page);
            return;
        }

        entry.triggered();
        root.closeMenu();
    }

    visible: false
    implicitWidth: root.menuWidth
    implicitHeight: Math.max(1, Math.min(root.maximumHeight, root.pageHeight))
    color: "transparent"
    grabFocus: true

    anchor {
        item: root.anchorItem
        edges: root.opensBelow ? (Edges.Bottom | Edges.Right) : (Edges.Top | Edges.Right)
        gravity: root.opensBelow ? (Edges.Bottom | Edges.Left) : (Edges.Top | Edges.Left)
        adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide
        margins.bottom: root.opensBelow ? Metrics.spacingXs : 0
        margins.top: root.opensBelow ? 0 : Metrics.spacingXs
    }

    onClosed: {
        closeTimer.stop();
        root.presented = false;

        if (root.openPending) {
            ++root.openGeneration;
            root.openPending = false;
        }

        root.releasePagesLater();
    }

    Timer {
        id: closeTimer

        interval: Motion.durationShort
        repeat: false
        onTriggered: {
            if (root.presented)
                return;
            root.visible = false;
            root.releasePagesLater();
        }
    }

    M3Panel {
        anchors.fill: parent
        radius: Metrics.radiusSm
        color: Theme.scheme.surfaceContainerHigh
        transformOrigin: root.opensBelow ? Item.TopRight : Item.BottomRight
        opacity: root.presented ? 1 : 0
        scale: root.presented ? 1 : 0.92

        Behavior on opacity {
            NumberAnimation {
                duration: Motion.durationShort
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            enabled: !Motion.reducedMotion

            NumberAnimation {
                duration: Motion.durationExpressiveFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.expressiveGentleSpatialCurve
            }
        }

        M3PageStack {
            id: menuStack

            anchors.fill: parent
            clip: true
        }
    }

    Component {
        id: menuPageComponent

        SystemTrayMenuPage {
            id: page

            menuWidth: root.menuWidth
            menuPadding: root.menuPadding
            maximumHeight: root.maximumHeight
            onBackRequested: menuStack.pop(M3PageStack.Immediate)
            onEntryActivated: entry => root.activateEntry(entry, page)
        }
    }
}
