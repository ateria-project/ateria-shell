import QtQuick
import QtQuick.Controls.Basic
import qs.shell
import qs.theme

AbstractButton {
    id: root

    property var screen: null

    Accessible.name: qsTr("Open application launcher")
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    implicitWidth: 30
    implicitHeight: 28
    onClicked: SurfaceController.toggleLauncher(root.screen)

    background: Rectangle {
        radius: Metrics.radiusSm
        color: SurfaceController.launcherOpen ? Theme.scheme.secondaryContainer : "transparent"

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: SurfaceController.launcherOpen ? Theme.scheme.onSecondaryContainer : Theme.scheme.onSurface
            opacity: root.down ? Theme.statePressedOpacity : root.hovered ? Theme.stateHoverOpacity : root.visualFocus ? Theme.stateFocusOpacity : 0
        }
    }

    contentItem: LauncherIcon {
        mode: BarSettings.launcherIcon
        customIcon: BarSettings.launcherCustomIcon
        color: SurfaceController.launcherOpen ? Theme.scheme.onSecondaryContainer : Theme.scheme.onSurface
        iconSize: 20
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }
}
