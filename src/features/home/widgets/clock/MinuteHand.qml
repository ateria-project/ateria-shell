pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design

// Port of end4's MinuteHand.
Item {
    id: root

    anchors.fill: parent

    required property int clockMinute
    property real scaleFactor: 1
    property string style: "medium"
    property real handLength: 95 * root.scaleFactor
    property real handWidth: (root.style === "bold" ? 20 : root.style === "medium" ? 12 : 5) * root.scaleFactor
    property color color: Theme.colors.tertiary

    rotation: -90 + (360 / 60) * root.clockMinute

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
        x: {
            let position = parent.width / 2 - root.handWidth / 2;
            if (root.style === "classic")
                position -= 15 * root.scaleFactor;
            return position;
        }
        width: root.handLength
        height: root.handWidth
        radius: root.style === "classic" ? 2 * root.scaleFactor : root.handWidth / 2
        color: root.color

        Behavior on height {
            NumberAnimation {
                duration: Motion.scaled(300)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.emphasizedCurve
            }
        }

        Behavior on x {
            NumberAnimation {
                duration: Motion.scaled(300)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.emphasizedCurve
            }
        }
    }
}
