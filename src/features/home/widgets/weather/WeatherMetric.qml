import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components

// One detail chip of the weather widget, matching end4's metric cards: with a
// label it is an icon beside a label/value column, without one it is just a
// centered icon and value. The parent layout owns the chip's size.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property string value: ""
    property int iconSize: 16
    property int valueSize: 12
    property int contentMargins: 8
    property int contentSpacing: 6
    readonly property bool labeled: root.label.length > 0

    radius: 23
    color: Theme.colors.surfaceVariant

    RowLayout {
        anchors.fill: parent
        anchors.margins: root.contentMargins
        spacing: root.contentSpacing
        visible: root.labeled

        M3Icon {
            name: root.icon
            size: root.iconSize
            color: Theme.colors.primary
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            M3Text {
                Layout.fillWidth: true
                text: root.label
                font.pixelSize: 12
                color: Theme.colors.onSurfaceVariant
                opacity: 0.6
            }

            M3Text {
                Layout.fillWidth: true
                text: root.value
                font.pixelSize: root.valueSize
                font.weight: Font.Bold
                color: Theme.colors.onSurfaceVariant
            }
        }
    }

    RowLayout {
        anchors.centerIn: parent
        spacing: root.contentSpacing
        visible: !root.labeled

        M3Icon {
            name: root.icon
            size: root.iconSize
            color: Theme.colors.primary
        }

        M3Text {
            text: root.value
            font.pixelSize: root.valueSize
            font.weight: Font.Bold
            color: Theme.colors.onSurfaceVariant
        }
    }
}
