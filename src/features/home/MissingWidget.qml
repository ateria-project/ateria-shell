import QtQuick
import qs.src.design
import qs.src.design.components
import "components"

// Placeholder for a widget whose type is no longer registered. The instance
// stays in the layout so a temporarily missing plugin never deletes data.
Item {
    id: root

    property var widgetConfig: ({})
    property var home: null

    WidgetCard {
        anchors.fill: parent
        backgroundMode: "solid"
        tint: Theme.colors.surfaceContainerHigh

        Column {
            anchors.centerIn: parent
            spacing: Metrics.sm

            M3Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: "extension_off"
                size: Metrics.iconLg
                color: Theme.colors.onSurfaceVariant
            }

            M3Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Unavailable widget")
                role: Typography.TitleSmall
            }

            M3Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("This widget type is not installed")
                role: Typography.BodySmall
                muted: true
            }
        }
    }
}
