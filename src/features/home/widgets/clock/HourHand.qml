pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design

// Port of end4's HourHand: a rotating bar whose fill fades for hollow style.
Item {
    id: root

    required property int clockHour
    required property int clockMinute
    property real scaleFactor: 1
    property real handLength: 72 * root.scaleFactor
    property real handWidth: 20 * root.scaleFactor
    property string style: "fill"
    property color color: Theme.colors.primary

    property real fillColorAlpha: root.style === "hollow" ? 0 : 1

    Behavior on fillColorAlpha {
        NumberAnimation {
            duration: Motion.scaled(300)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.emphasizedCurve
        }
    }

    rotation: -90 + (360 / 12) * (root.clockHour + root.clockMinute / 60)

    Behavior on rotation {
        RotationAnimation {
            direction: RotationAnimation.Clockwise
            duration: Motion.scaled(300)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.emphasizedCurve
        }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: (parent.width - root.handWidth) / 2 - 15 * root.scaleFactor * (root.style === "classic")
        width: root.handLength
        height: root.style === "classic" ? 8 * root.scaleFactor : root.handWidth
        radius: root.style === "classic" ? 2 * root.scaleFactor : root.handWidth / 2
        color: Qt.rgba(root.color.r, root.color.g, root.color.b, root.fillColorAlpha)
        border.color: root.color
        border.width: 4 * root.scaleFactor

        Behavior on x {
            NumberAnimation {
                duration: Motion.scaled(300)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.emphasizedCurve
            }
        }
    }
}
