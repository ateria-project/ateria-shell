import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.src.app
import qs.src.design
import qs.src.design.components

// One panel window with consistent dismissal, surface chrome and keyboard
// policy. Panels provide content and a preferred size; they do not repeat the
// window/overlay/keyline boilerplate.
PanelWindow {
    id: root

    property string surfaceId: ""
    property bool open: false
    property var targetScreen: null
    property var fallbackScreen: null
    property real preferredWidth: Metrics.panelMaxWidth
    property real preferredHeight: Metrics.panelMaxHeight
    property int surfaceRadius: Metrics.radiusLg
    property color surfaceColor: Theme.panelSurface
    property bool dismissOnOutsideClick: true

    default property alias content: contentItem.data
    readonly property alias surfaceItem: surface

    screen: root.targetScreen ?? root.fallbackScreen
    visible: root.open
    color: "transparent"
    implicitWidth: root.preferredWidth
    implicitHeight: root.preferredHeight

    anchors {
        top: true
        right: true
        bottom: true
        left: true
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: 0
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    Shortcut {
        sequence: "Escape"
        enabled: root.open
        onActivated: SurfaceController.close(root.surfaceId)
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open && root.dismissOnOutsideClick
        onClicked: SurfaceController.close(root.surfaceId)
    }

    M3Surface {
        id: surface

        width: root.preferredWidth
        height: root.preferredHeight
        radius: root.surfaceRadius
        surfaceColor: root.surfaceColor

        anchors {
            top: parent.top
            right: parent.right
            topMargin: Metrics.panelGap
            rightMargin: Metrics.panelGap
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        FocusScope {
            id: contentItem
            anchors.fill: parent
            anchors.margins: Metrics.lg
            focus: root.open
        }
    }
}
