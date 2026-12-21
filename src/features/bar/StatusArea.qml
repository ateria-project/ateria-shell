import QtQuick
import QtQuick.Templates as T
import qs.src.app
import qs.src.design
import qs.src.design.components
import qs.src.services.audio
import qs.src.services.network
import qs.src.services.power
import qs.src.services.screenrecording

T.AbstractButton {
    id: root

    property var screen: null
    property bool hasBattery: false
    property bool recording: false
    readonly property bool active: SurfaceController.quickSettingsOpen
        && SurfaceController.quickSettingsScreen === root.screen
    readonly property color iconColor: root.active ? Theme.accentContent("status") : Theme.colors.onSurface
    readonly property color alertColor: root.active ? root.iconColor : Theme.colors.error

    onClicked: SurfaceController.toggle("quicksettings", root.screen, true)
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    horizontalPadding: 10
    implicitWidth: contentItem.implicitWidth + horizontalPadding * 2
    implicitHeight: 28
    scale: root.down ? 0.96 : 1

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    background: Rectangle {
        radius: Metrics.radiusFull
        color: root.active ? Theme.accentFill("status") : Theme.pillRest

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.iconColor
            opacity: root.down ? 0.12 : root.hovered ? 0.08 : root.visualFocus ? 0.12 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.durationShort
                    easing.type: Motion.easingStandard
                    easing.bezierCurve: Motion.standardCurve
                }
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: Motion.durationMedium
                easing.type: Motion.easingStandard
                easing.bezierCurve: Motion.standardCurve
            }
        }
    }

    contentItem: Row {
        spacing: Metrics.spacingSm

        M3Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: NetworkService.wiredConnected ? "settings_ethernet" : NetworkService.iconName
            size: NetworkService.wiredConnected ? 22 : 18
            opticalSize: 20
            weight: 500
            filled: false
            color: root.iconColor
        }

        M3Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: AudioService.iconName
            size: 20
            opticalSize: 20
            weight: 500
            filled: false
            color: root.iconColor
        }

        M3Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.hasBattery && PowerService.hasBattery
            name: PowerService.batteryIconName
            size: 20
            opticalSize: 20
            weight: 500
            filled: false
            color: PowerService.critical ? root.alertColor : root.iconColor
        }

        M3Icon {
            id: recordIcon

            anchors.verticalCenter: parent.verticalCenter
            visible: root.recording
            name: "screen_record"
            size: 18
            opticalSize: 20
            weight: 500
            filled: true
            color: root.alertColor

            SequentialAnimation on opacity {
                running: root.recording && recordIcon.visible && !Motion.reducedMotion
                loops: Animation.Infinite

                NumberAnimation {
                    from: 1.0
                    to: 0.4
                    duration: 1000
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    from: 0.4
                    to: 1.0
                    duration: 1000
                    easing.type: Easing.InOutSine
                }
            }
        }

        M3Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.recording
            text: ScreenRecorderService.elapsedText
            color: root.alertColor
            font.features: ({ "tnum": 1 })
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    Connections {
        target: Motion

        function onReducedMotionChanged() {
            if (Motion.reducedMotion)
                recordIcon.opacity = 1;
        }
    }

    Behavior on scale {
        enabled: !Motion.reducedMotion

        SpringAnimation {
            spring: Motion.fastSpatialSpring
            damping: Motion.fastSpatialDamping
            mass: Motion.fastSpatialMass
            epsilon: Motion.fastSpatialEpsilon
        }
    }
}
