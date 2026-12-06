import QtQuick
import QtQuick.Templates as T
import qs.src.design

T.CheckBox {
    id: root

    implicitHeight: Metrics.controlMd
    spacing: Metrics.sm
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.CheckBox
    Accessible.name: root.text

    indicator: Rectangle {
        implicitWidth: 20
        implicitHeight: 20
        x: root.leftPadding
        y: parent.height / 2 - height / 2
        radius: Metrics.radiusSm / 2
        color: root.checked ? Theme.colors.primary : "transparent"
        border.width: 2
        border.color: root.checked ? Theme.colors.primary : Theme.colors.outline

        M3Icon {
            anchors.centerIn: parent
            visible: root.checked
            name: "check"
            size: 16
            color: Theme.colors.onPrimary
        }
    }

    contentItem: M3Text {
        leftPadding: root.indicator.width + root.spacing
        text: root.text
        role: Typography.BodyMedium
        verticalAlignment: Text.AlignVCenter
    }
}
