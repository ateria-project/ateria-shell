import QtQuick
import QtQuick.Templates as T
import Quickshell
import qs.src.app
import qs.src.design
import qs.src.design.components
import qs.src.services.bar
import "ClockFormat.js" as ClockFormat

T.AbstractButton {
    id: root

    property var screen: null
    property bool showBackgroundPill: false

    readonly property var clockOptions: ({
            "showDate": BarSettings.clockShowDate,
            "dateOrder": BarSettings.clockDateOrder,
            "showWeekday": BarSettings.clockShowWeekday,
            "weekdayStyle": BarSettings.clockWeekdayStyle,
            "showDay": BarSettings.clockShowDay,
            "showMonth": BarSettings.clockShowMonth,
            "monthStyle": BarSettings.clockMonthStyle,
            "showYear": BarSettings.clockShowYear,
            "format24Hour": BarSettings.clock24h,
            "showSeconds": BarSettings.clockShowSeconds,
            "dateTimeSeparator": BarSettings.clockDateSeparator
        })

    implicitWidth: label.implicitWidth + 24
    implicitHeight: 28

    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    Accessible.role: Accessible.Button
    Accessible.name: "Open calendar"
    onClicked: SurfaceController.toggle("calendar", root.screen, true)
    scale: root.down ? 0.96 : 1

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    background: Rectangle {
        radius: Metrics.radiusFull
        color: SurfaceController.calendarOpen
            ? Theme.accentFill("clock")
            : ((root.hovered || root.down || root.visualFocus || root.showBackgroundPill)
                ? Theme.pillRest
                : "transparent")

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: SurfaceController.calendarOpen ? Theme.accentContent("clock") : Theme.colors.onSurface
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
            text: ClockFormat.format(clock.date, root.clockOptions)
            color: SurfaceController.calendarOpen ? Theme.accentContent("clock") : Theme.colors.onSurface
            font.features: ({ "tnum": BarSettings.clockTabularNumbers ? 1 : 0 })
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
    }

    SystemClock {
        id: clock
        precision: BarSettings.clockShowSeconds ? SystemClock.Seconds : SystemClock.Minutes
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
