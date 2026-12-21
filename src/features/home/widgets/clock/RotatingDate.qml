pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design
import qs.src.design.components

// Port of end4's dateIndicator/RotatingDate: the weekday/date text laid out
// around the dial edge, rotating with the seconds when second precision is on.
Item {
    id: root

    property color color: Theme.colors.onSecondaryContainer
    property real scaleFactor: 1
    property date now: new Date()
    property bool secondPrecision: false
    property real angleStep: 12 * Math.PI / 180
    property string dateText: Qt.locale().toString(root.now, "ddd dd")

    readonly property int clockSecond: root.now.getSeconds()

    property real radius: 90 * root.scaleFactor

    Behavior on radius {
        NumberAnimation {
            duration: Motion.scaled(300)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.emphasizedCurve
        }
    }

    rotation: {
        if (!root.secondPrecision)
            return 0;
        return (360 / 60 * root.clockSecond) + 180 - (root.angleStep / Math.PI * 180 * root.dateText.length) / 2;
    }

    Repeater {
        model: root.dateText.length

        delegate: M3Text {
            required property int index
            property real angle: index * root.angleStep - Math.PI / 2
            x: root.width / 2 + root.radius * Math.cos(angle) - width / 2
            y: root.height / 2 + root.radius * Math.sin(angle) - height / 2
            rotation: angle * 180 / Math.PI + 90
            color: root.color
            font.family: Typography.displayFamily
            font.pixelSize: 30 * root.scaleFactor
            text: root.dateText.charAt(index)
        }
    }
}
