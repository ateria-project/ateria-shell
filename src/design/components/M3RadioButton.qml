import QtQuick
import QtQuick.Templates as T
import qs.src.design

T.RadioButton {
    id: root

    implicitHeight: Metrics.controlMd
    spacing: Metrics.sm
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.RadioButton
    Accessible.name: root.text

    indicator: Rectangle {
        implicitWidth: 20
        implicitHeight: 20
        x: root.leftPadding
        y: parent.height / 2 - height / 2
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: root.checked ? Theme.colors.primary : Theme.colors.outline

        Rectangle {
            anchors.centerIn: parent
            visible: root.checked
            width: 10
            height: 10
            radius: width / 2
            color: Theme.colors.primary
        }
    }

    contentItem: M3Text {
        leftPadding: root.indicator.width + root.spacing
        text: root.text
        role: Typography.BodyMedium
        verticalAlignment: Text.AlignVCenter
    }
}
