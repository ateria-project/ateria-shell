pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design

// Port of end4's TimeColumn: the stacked HH / MM / AM-PM numbers inside the
// cookie dial.
Column {
    id: root

    property var clockNumbers: []
    property bool isEnabled: true
    property color color: Theme.colors.onSecondaryContainer
    property bool hourMarksEnabled: false
    property real scaleFactor: 1

    spacing: -16 * root.scaleFactor

    Repeater {
        model: root.clockNumbers

        delegate: ClockText {
            required property string modelData

            text: modelData.padStart(2, "0")
            property bool isAmPm: !text.match(/\d{2}/i)
            property real numberSizeWithoutGlow: (isAmPm ? 26 : 68) * root.scaleFactor
            property real numberSizeWithGlow: (isAmPm ? 20 : 40) * root.scaleFactor
            property real numberSize: root.hourMarksEnabled ? numberSizeWithGlow : numberSizeWithoutGlow

            anchors.horizontalCenter: root.horizontalCenter
            color: root.color
            font.family: Typography.displayFamily
            font.weight: Font.Bold
            font.pixelSize: numberSize

            Behavior on numberSize {
                NumberAnimation {
                    duration: Motion.scaled(300)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Motion.emphasizedCurve
                }
            }
        }
    }
}
