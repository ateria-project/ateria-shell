import QtQuick
import QtQuick.Templates as T
import qs.src.app
import qs.src.design
import qs.src.design.components

T.AbstractButton {
    id: root

    property var screen: null

    Accessible.role: Accessible.Button
    Accessible.name: "Toggle wallpaper switcher"
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    implicitWidth: 30
    implicitHeight: 28
    onClicked: SurfaceController.toggle("wallpaper", root.screen, true)

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    background: Rectangle {
        radius: Metrics.radiusSm
        color: SurfaceController.wallpaperOpen ? Theme.accentFill("wallpaper") : "transparent"

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: SurfaceController.wallpaperOpen ? Theme.accentContent("wallpaper") : Theme.colors.onSurface
            opacity: root.down ? Theme.statePressedOpacity : root.hovered ? Theme.stateHoverOpacity : root.visualFocus ? Theme.stateFocusOpacity : 0
        }
    }

    contentItem: M3Icon {
        name: "wallpaper"
        size: 20
        color: SurfaceController.wallpaperOpen ? Theme.accentContent("wallpaper") : Theme.colors.onSurface
        opacity: 0.95
    }
}
