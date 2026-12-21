pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design

// Port of end4's SecondHand. Rotation only animates while the cookie clock is
// set to rotate constantly; end4 deliberately skips the per-second tween
// otherwise because it is expensive.
Item {
    id: root

    anchors.fill: parent

    property int clockSecond
    property real scaleFactor: 1
    property real handWidth: 2 * root.scaleFactor
    property real handLength: 95 * root.scaleFactor
    property real dotSize: 20 * root.scaleFactor
    property string style: "hide"
    property color color: Theme.colors.primary
    property bool smoothRotation: false

    rotation: (360 / 60 * root.clockSecond) + 90

    Behavior on rotation {
        enabled: root.smoothRotation
        RotationAnimation {
            direction: RotationAnimation.Clockwise
            duration: 1000
            easing.type: Easing.InOutQuad
        }
    }

    Rectangle {
        anchors {
            left: parent.left
            verticalCenter: parent.verticalCenter
            leftMargin: 10 * root.scaleFactor + (root.style === "dot" ? root.dotSize : 0)
        }
        implicitWidth: root.style === "dot" ? root.dotSize : root.handLength
        implicitHeight: root.style === "dot" ? root.dotSize : root.handWidth
        radius: Math.min(width, height) / 2
        color: root.color

        Behavior on implicitHeight {
            NumberAnimation {
                duration: Motion.scaled(300)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.emphasizedCurve
            }
        }

        Behavior on implicitWidth {
            NumberAnimation {
                duration: Motion.scaled(300)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.emphasizedCurve
            }
        }
    }

    // Classic style dot in the middle of the hand.
    Rectangle {
        visible: root.style === "classic"
        anchors {
            left: parent.left
            verticalCenter: parent.verticalCenter
            leftMargin: 40 * root.scaleFactor
        }
        implicitWidth: root.style === "classic" ? 14 * root.scaleFactor : 0
        implicitHeight: implicitWidth
        color: root.color
        radius: Metrics.radiusMd

        Behavior on implicitWidth {
            NumberAnimation {
                duration: Motion.scaled(300)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.emphasizedCurve
            }
        }
    }
}
