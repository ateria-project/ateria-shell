import QtQuick
import qs.src.design
import qs.src.design.components

// Substitution for end4's UserAvatar: this shell has no avatar service, so the
// picture from ~/.face is replaced by the user's initial (or a person icon
// when there is no name). Geometry, radius and border stay with the caller so
// every layout keeps end4's sizes.
Rectangle {
    id: root

    property string userName: "User"
    property real iconSize: 32
    property color iconColor: Theme.colors.onPrimaryContainer

    readonly property string initial: root.userName.length > 0
        ? root.userName.charAt(0).toUpperCase()
        : ""

    implicitWidth: 48
    implicitHeight: 48
    radius: width / 2
    color: Theme.colors.primaryContainer

    M3Text {
        anchors.centerIn: parent
        visible: root.initial.length > 0
        text: root.initial
        font.pixelSize: Math.max(12, Math.min(root.width, root.height) * 0.42)
        font.weight: Font.DemiBold
        color: root.iconColor
    }

    M3Icon {
        anchors.centerIn: parent
        visible: root.initial.length === 0
        name: "person"
        size: root.iconSize
        color: root.iconColor
    }
}
