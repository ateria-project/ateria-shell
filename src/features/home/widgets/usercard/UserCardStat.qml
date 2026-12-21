import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components

// One uptime figure of the wide user card: a bold value over a muted label.
ColumnLayout {
    id: root

    property string value: ""
    property string label: ""

    spacing: 0

    M3Text {
        Layout.alignment: Qt.AlignHCenter
        text: root.value
        font.pixelSize: 16
        font.weight: Font.Bold
        color: Theme.colors.onPrimaryContainer
    }

    M3Text {
        Layout.alignment: Qt.AlignHCenter
        text: root.label
        font.pixelSize: 12
        color: Theme.colors.onPrimaryContainer
        opacity: 0.6
    }
}
