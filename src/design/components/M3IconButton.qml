import QtQuick
import QtQuick.Controls
import qs.src.design

// Icon-only button with an enforced accessible label.
M3Button {
    id: root

    property int buttonSize: Metrics.controlMd

    style: M3Button.Text
    implicitWidth: root.buttonSize
    implicitHeight: root.buttonSize
    leftPadding: 0
    rightPadding: 0
    Accessible.name: root.accessibleLabel.length > 0 ? root.accessibleLabel : root.iconName

    ToolTip.visible: root.hovered && root.accessibleLabel.length > 0
    ToolTip.text: root.accessibleLabel
    ToolTip.delay: 600
    ToolTip.timeout: 3000
}
