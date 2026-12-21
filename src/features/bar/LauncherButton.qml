import QtQuick
import QtQuick.Templates as T
import qs.src.app
import qs.src.design
import qs.src.services.bar

T.AbstractButton {
    id: root

    property var screen: null

    Accessible.role: Accessible.Button
    Accessible.name: "Open application launcher"
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    implicitWidth: 30
    implicitHeight: 28
    onClicked: SurfaceController.toggle("launcher", root.screen, true)

    background: Rectangle {
        radius: Metrics.radiusSm
        color: SurfaceController.launcherOpen ? Theme.accentFill("launcher") : "transparent"

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: SurfaceController.launcherOpen ? Theme.accentContent("launcher") : Theme.colors.onSurface
            opacity: root.down ? Theme.statePressedOpacity : root.hovered ? Theme.stateHoverOpacity : root.visualFocus ? Theme.stateFocusOpacity : 0
        }
    }

    contentItem: LauncherIcon {
        mode: BarSettings.launcherIcon
        customIcon: BarSettings.launcherCustomIcon
        color: SurfaceController.launcherOpen ? Theme.accentContent("launcher") : Theme.colors.onSurface
        iconSize: 20
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }
}
