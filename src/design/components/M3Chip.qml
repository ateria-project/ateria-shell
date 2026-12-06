import QtQuick
import QtQuick.Templates as T
import qs.src.design

// Selectable assist chip.
T.AbstractButton {
    id: root

    property string iconName: ""
    property bool selected: false

    implicitHeight: Metrics.controlSm
    leftPadding: Metrics.md
    rightPadding: Metrics.md
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.Button
    Accessible.name: root.text
    Accessible.checked: root.selected

    background: Rectangle {
        radius: height / 2
        color: root.selected ? Theme.colors.secondaryContainer : "transparent"
        border.width: 1
        border.color: root.selected ? Theme.colors.secondaryContainer : Theme.colors.outline
    }

    contentItem: Row {
        anchors.centerIn: parent
        spacing: Metrics.xs

        M3Icon {
            visible: root.iconName.length > 0
            anchors.verticalCenter: parent.verticalCenter
            name: root.iconName
            size: Metrics.iconSm
            color: root.selected ? Theme.colors.onSecondaryContainer : Theme.colors.onSurfaceVariant
        }

        M3Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            role: Typography.LabelMedium
            color: root.selected ? Theme.colors.onSecondaryContainer : Theme.colors.onSurface
        }
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
