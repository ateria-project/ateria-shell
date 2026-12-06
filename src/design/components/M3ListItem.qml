pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import qs.src.design

// Standard list row: leading icon, title/subtitle, trailing content.
T.AbstractButton {
    id: root

    property string iconName: ""
    property string title: ""
    property string subtitle: ""
    property string trailingIcon: ""
    property bool showChevron: false

    implicitHeight: root.subtitle.length > 0 ? Metrics.listRowLg : Metrics.listRowMd
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.Button
    Accessible.name: root.title

    background: Rectangle {
        radius: Metrics.radiusSm
        color: root.hovered || root.visualFocus ? Theme.pillRest : "transparent"
    }

    contentItem: Row {
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: Metrics.md
            rightMargin: Metrics.md
        }
        spacing: Metrics.md

        M3Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.iconName.length > 0
            name: root.iconName
            size: Metrics.iconMd
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - (root.iconName.length > 0 ? Metrics.iconMd + Metrics.md : 0)

            M3Text {
                width: parent.width
                text: root.title
                role: Typography.TitleSmall
            }

            M3Text {
                width: parent.width
                visible: root.subtitle.length > 0
                text: root.subtitle
                role: Typography.BodySmall
                muted: true
            }
        }

        M3Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.trailingIcon.length > 0
            name: root.trailingIcon
            size: Metrics.iconSm
        }

        M3Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showChevron
            name: "chevron_right"
            size: Metrics.iconSm
            color: Theme.colors.onSurfaceVariant
        }
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
