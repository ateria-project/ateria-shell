import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import qs.components
import qs.shell
import qs.theme

AbstractButton {
    id: root

    property var screen: null

    // Keeps the background pill visible at rest, matching the status area.
    property bool showBackgroundPill: false

    implicitWidth: label.implicitWidth + 24
    implicitHeight: 28

    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    onClicked: SurfaceController.toggleCalendar(root.screen)
    scale: root.down ? 0.96 : 1

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    background: Rectangle {
        radius: Metrics.radiusFull
        color: SurfaceController.calendarOpen
            ? Theme.scheme.secondaryContainer
            : ((root.hovered || root.down || root.visualFocus || root.showBackgroundPill)
                ? Theme.scheme.surfaceContainer
                : "transparent")

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: SurfaceController.calendarOpen ? Theme.scheme.onSecondaryContainer : Theme.scheme.onSurface
            opacity: (root.down || SurfaceController.calendarOpen) ? 0.12 : root.hovered ? 0.08 : root.visualFocus ? 0.12 : 0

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

    contentItem: Item {
        M3Text {
            id: label
            anchors.centerIn: parent
            text: Qt.formatDateTime(clock.date, "ddd, d MMMM   •   h:mm AP")
            color: SurfaceController.calendarOpen ? Theme.scheme.onSecondaryContainer : Theme.scheme.onSurface
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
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
