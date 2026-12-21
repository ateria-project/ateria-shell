import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import qs.src.features.shared
import qs.src.design.components
import qs.src.features.weather.components
import qs.src.services.weather
import qs.src.app
import qs.src.design

TransientPanelWindow {
    id: root

    readonly property real panelWidth: Math.min(700, Math.max(320,
        (root.surfaceWidth > 0 ? root.surfaceWidth : 1920) - 80))
    readonly property real panelX: SurfaceController.anchoredX(
        SurfaceController.anchorXFor("weather"), root.panelWidth, root.surfaceWidth, 8)

    open: SurfaceController.weatherOpen
    targetScreen: SurfaceController.weatherScreen
    transitionsEnabled: true
    implicitWidth: root.panelWidth
    implicitHeight: contentLayout.implicitHeight + Metrics.spacingLg * 2
    color: "transparent"
    WlrLayershell.exclusiveZone: 0
    property bool selectionReady: false

    onOpenChanged: {
        root.selectionReady = false;
        if (root.open) {
            WeatherService.selectDay(0);
            selectionGuard.restart();
        }
    }

    Component.onCompleted: {
        if (root.open) {
            WeatherService.selectDay(0);
            selectionGuard.restart();
        }
    }

    Timer {
        id: selectionGuard

        interval: 250
        repeat: false
        onTriggered: root.selectionReady = true
    }

    onTransitionRequested: (entering, generation) => panelTransition.transition(entering, generation)

    anchors {
        top: true
        right: true
        bottom: true
        left: true
    }

    DismissibleOverlay {
        excludedItem: panelSurface.presentationItem
        enabled: root.interactive
        onDismissed: SurfaceController.close("weather")
    }

    M3Surface {
        id: panelSurface

        width: root.implicitWidth
        height: root.implicitHeight
        radius: Metrics.radiusXl
        color: Theme.scheme.surfaceContainerLow

        x: root.panelX
        y: root.panelY(panelSurface.height, 8)

        ColumnLayout {
            id: contentLayout

            spacing: Metrics.spacingMd

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: Metrics.spacingLg
                rightMargin: Metrics.spacingLg
                topMargin: Metrics.spacingLg
            }

            WeatherHero {
                id: weatherHero

                Layout.fillWidth: true
                active: root.open || root.visible
            }

            Item {
                id: dailyRowContainer

                Layout.fillWidth: true
                Layout.preferredHeight: Metrics.spacingXl * 4

                RowLayout {
                    id: dailyRow

                    anchors.fill: parent
                    spacing: Metrics.spacingSm

                    Repeater {
                        id: dailyRepeater

                        model: WeatherService.visibleForecast

                    delegate: Rectangle {
                        id: dayCard

                        required property var modelData
                        required property int index

                        readonly property bool selected: index === WeatherService.selectedDay
                        readonly property bool hovered: dayPointer.containsMouse

                        Layout.fillWidth: true
                        Layout.preferredHeight: Metrics.spacingXl * 4
                        radius: Metrics.radiusMd
                        color: selected
                            ? Theme.scheme.secondaryContainer
                            : (hovered ? Theme.scheme.surfaceContainerHighest : Theme.scheme.surfaceContainerHigh)
                        scale: selected ? 1 : (hovered ? 1.02 : 1)

                        Behavior on color {
                            ColorAnimation { duration: Motion.durationShort }
                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: Motion.durationShort
                                easing.type: Motion.easingStandard
                                easing.bezierCurve: Motion.standardCurve
                            }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Metrics.spacingSm

                            M3Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.label
                                color: dayCard.selected ? Theme.scheme.onSecondaryContainer : Theme.scheme.onSurfaceVariant
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }

                            Image {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: Metrics.spacingXl + Metrics.spacingXs
                                Layout.preferredHeight: Metrics.spacingXl + Metrics.spacingXs
                                source: WeatherService.iconSourceFor(modelData.code, true)
                                sourceSize.width: 64
                                sourceSize.height: 64
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                cache: false
                                smooth: true
                            }

                            M3Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: qsTr("%1°/%2°").arg(Math.round(modelData.high)).arg(Math.round(modelData.low))
                                color: dayCard.selected ? Theme.scheme.onSecondaryContainer : Theme.scheme.onSurface
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                        }

                        MouseArea {
                            id: dayPointer

                            anchors.fill: parent
                            enabled: root.selectionReady
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: WeatherService.selectDay(index)
                        }
                    }
                }
                }

                Rectangle {
                    id: daySelectionIndicator

                    readonly property var selectedCard: dailyRepeater.itemAt(WeatherService.selectedDay)

                    visible: selectedCard !== null
                    x: selectedCard ? selectedCard.x : 0
                    y: 0
                    width: selectedCard ? selectedCard.width : 0
                    height: dailyRow.height
                    radius: Metrics.radiusMd
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.scheme.primary
                    z: 2

                    Behavior on x {
                        NumberAnimation {
                            duration: Motion.durationSpatialDefault
                            easing.type: Motion.easingExpressiveSpatial
                            easing.bezierCurve: Motion.expressiveDefaultSpatialCurve
                        }
                    }
                }
            }
        }
    }

    SlideTransition {
        id: panelTransition

        target: panelSurface.presentationItem
        hiddenOffsetY: root.verticalSlideOffset(panelSurface.height, 8)
        onTransitionFinished: generation => root.completeTransition(generation)
    }
}
