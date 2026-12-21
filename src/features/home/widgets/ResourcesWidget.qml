pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components
import qs.src.services.home
import qs.src.services.power
import qs.src.services.resources
import "../components"

// Port of end4's ResourcesWidget: CPU, RAM and battery/disk cards. Doubles as
// the service's only consumer, so polling stops when the widget is gone.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null

    readonly property bool vertical: String(root.widgetConfig.vertical ?? "false") === "true"
    readonly property bool hasBattery: PowerService.hasBattery
    readonly property int cardSpacing: 12
    readonly property real cardWidth: root.vertical
        ? grid.width
        : (grid.width - root.cardSpacing * 2) / 3
    readonly property real cardHeight: root.vertical
        ? (grid.height - root.cardSpacing * 2) / 3
        : grid.height

    Component.onCompleted: ResourceUsage.consumers += 1
    Component.onDestruction: ResourceUsage.consumers -= 1

    component StatCard: WidgetCard {
        id: statCard

        property string icon: ""
        property string value: ""
        property string label: ""
        property string shapeName: "Cookie12Sided"
        property color containerColor: Theme.colors.primaryContainer
        property color accentColor: Theme.colors.primary

        backgroundMode: "solid"
        tint: statCard.containerColor
        tintOpacity: 1

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: -4

            MaterialShapeIcon {
                Layout.alignment: Qt.AlignRight
                wrappedShape: statCard.shapeName
                color: statCard.accentColor
                symbolColor: Theme.colors.onPrimary
                symbolName: statCard.icon
                iconSize: 18
                filled: true
                padding: 6
                implicitWidth: 34
                implicitHeight: 34
            }

            Item {
                Layout.fillHeight: true
            }

            M3Text {
                text: statCard.value
                font.pixelSize: 23
                font.weight: Font.Bold
                color: Theme.colors.onPrimaryContainer
            }

            M3Text {
                text: statCard.label
                font.pixelSize: 15
                color: Theme.colors.onPrimaryContainer
                opacity: 0.6
            }
        }
    }

    Grid {
        id: grid

        anchors.fill: parent
        columns: root.vertical ? 1 : 3
        spacing: root.cardSpacing

        Behavior on columns {
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }

        StatCard {
            width: root.cardWidth
            height: root.cardHeight
            icon: "planner_review"
            value: Math.round(ResourceUsage.cpuUsage * 100) + "%"
            label: "CPU"
            shapeName: "Gem"
        }

        StatCard {
            width: root.cardWidth
            height: root.cardHeight
            icon: "memory"
            value: Math.round(ResourceUsage.memoryUsedPercentage * 100) + "%"
            label: "RAM"
            shapeName: "Cookie4Sided"
            containerColor: Theme.colors.secondaryContainer
            accentColor: Theme.colors.secondary
        }

        StatCard {
            width: root.cardWidth
            height: root.cardHeight
            icon: root.hasBattery ? "battery_full" : "storage"
            value: root.hasBattery
                ? Math.round(PowerService.percentage * 100) + "%"
                : Math.round(ResourceUsage.diskUsedPercentage * 100) + "%"
            label: root.hasBattery ? "Battery" : "Disk"
            shapeName: "Cookie12Sided"
            containerColor: Theme.colors.tertiaryContainer
            accentColor: Theme.colors.tertiary
        }
    }

    TapHandler {
        onDoubleTapped: HomeService.setWidgetConfig(root.widgetId, "vertical",
            root.vertical ? "false" : "true")
    }
}
