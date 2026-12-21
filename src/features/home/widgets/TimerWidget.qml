pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components
import qs.src.services.home
import qs.src.services.timers
import "../components"

// Port of end4's TimerWidget: pomodoro, stopwatch and countdown cards.
// Right-click a card to reset it, click its shape to start or pause, and
// double-click the widget to flip the row/column layout.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null

    readonly property bool vertical: String(root.widgetConfig.vertical ?? "false") === "true"
    readonly property int cardSpacing: 12
    readonly property real cardWidth: root.vertical
        ? grid.width
        : (grid.width - root.cardSpacing * 2) / 3
    readonly property real cardHeight: root.vertical
        ? (grid.height - root.cardSpacing * 2) / 3
        : grid.height

    component TimerCard: WidgetCard {
        id: timerCard

        signal toggleRequested()
        signal resetRequested()

        property string icon: ""
        property string value: ""
        property string label: ""
        property bool running: false
        property string shapeName: "Cookie12Sided"
        property color containerColor: Theme.colors.primaryContainer
        property color accentColor: Theme.colors.primary
        property bool countdownControls: false

        backgroundMode: "solid"
        tint: timerCard.containerColor
        tintOpacity: 1

        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: timerCard.resetRequested()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: -4

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Item { Layout.fillWidth: true }

                MaterialShapeIcon {
                    wrappedShape: timerCard.shapeName
                    color: timerCard.accentColor
                    symbolColor: Theme.colors.onPrimary
                    symbolName: timerCard.running ? "pause" : timerCard.icon
                    iconSize: 18
                    filled: true
                    padding: 6
                    implicitWidth: 34
                    implicitHeight: 34

                    TapHandler {
                        onTapped: timerCard.toggleRequested()
                    }
                }
            }

            Item { Layout.fillHeight: true }

            ColumnLayout {
                Layout.leftMargin: 2
                spacing: -4

                M3Text {
                    text: timerCard.value
                    font.pixelSize: 17
                    font.weight: Font.Bold
                    font.features: ({ "tnum": 1 })
                    color: Theme.colors.onPrimaryContainer
                }

                M3Text {
                    text: timerCard.label
                    font.pixelSize: 15
                    color: Theme.colors.onPrimaryContainer
                    opacity: 0.6
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: timerCard.countdownControls ? 22 : 0
                Layout.topMargin: timerCard.countdownControls ? 6 : 0
                visible: timerCard.countdownControls
                spacing: 4

                Repeater {
                    model: [1, 5]

                    delegate: Rectangle {
                        required property int modelData

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: height / 2
                        color: Qt.rgba(Theme.colors.onTertiaryContainer.r,
                            Theme.colors.onTertiaryContainer.g,
                            Theme.colors.onTertiaryContainer.b, 0.15)

                        M3Text {
                            anchors.centerIn: parent
                            text: "+" + modelData + "m"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: Theme.colors.onPrimaryContainer
                        }

                        TapHandler {
                            onTapped: TimerService.addCountdownMinutes(modelData)
                        }
                    }
                }
            }
        }
    }

    Grid {
        id: grid

        anchors.fill: parent
        columns: root.vertical ? 1 : 3
        rows: root.vertical ? 3 : 1
        spacing: root.cardSpacing

        Behavior on columns {
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }

        TimerCard {
            width: root.cardWidth
            height: root.cardHeight
            icon: TimerService.pomodoroBreak ? "coffee" : "visibility"
            value: TimerService.formatSeconds(TimerService.pomodoroSecondsLeft)
            label: TimerService.pomodoroBreak ? "Break" : "Focus"
            running: TimerService.pomodoroRunning
            containerColor: Theme.colors.tertiaryContainer
            accentColor: Theme.colors.tertiary
            shapeName: "Flower"
            onToggleRequested: TimerService.togglePomodoro()
            onResetRequested: TimerService.resetPomodoro()
        }

        TimerCard {
            width: root.cardWidth
            height: root.cardHeight
            icon: "timer"
            value: TimerService.formatSeconds(TimerService.stopwatchTime / 100)
            label: "Stopwatch"
            running: TimerService.stopwatchRunning
            containerColor: Theme.colors.secondaryContainer
            accentColor: Theme.colors.secondary
            shapeName: "Sunny"
            onToggleRequested: TimerService.toggleStopwatch()
            onResetRequested: TimerService.stopwatchReset()
        }

        TimerCard {
            width: root.cardWidth
            height: root.cardHeight
            icon: "hourglass_top"
            value: TimerService.formatSeconds(TimerService.countdownSecondsLeft)
            label: "Countdown"
            running: TimerService.countdownRunning
            shapeName: "Bun"
            countdownControls: true
            onToggleRequested: TimerService.toggleCountdown()
            onResetRequested: TimerService.resetCountdown()
        }
    }

    TapHandler {
        onDoubleTapped: HomeService.setWidgetConfig(root.widgetId, "vertical",
            root.vertical ? "false" : "true")
    }
}
