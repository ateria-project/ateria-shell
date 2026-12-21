pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design

// Port of end4's minuteMarks/Lines: 12 hour lines plus 60 minute ticks.
Item {
    id: root

    property real margins: 10
    property color color: Theme.colors.onSecondaryContainer

    property real hourLineSize: 4
    property real minuteLineSize: 2
    property real hourLineLength: 18
    property real minuteLineLength: 7
    property real scaleFactor: 1

    property int hours: 12
    property int minutes: 60

    Repeater {
        model: root.hours

        Item {
            required property int index
            rotation: 360 / root.hours * index
            anchors.fill: parent

            Rectangle {
                anchors {
                    left: parent.left
                    verticalCenter: parent.verticalCenter
                    leftMargin: root.margins
                }
                implicitWidth: root.hourLineLength * root.scaleFactor
                implicitHeight: root.hourLineSize * root.scaleFactor
                radius: implicitWidth / 2
                color: root.color
            }
        }
    }

    Repeater {
        model: root.minutes

        Item {
            required property int index
            rotation: 360 / root.minutes * index
            anchors.fill: parent

            Rectangle {
                anchors {
                    left: parent.left
                    verticalCenter: parent.verticalCenter
                    leftMargin: root.margins
                }
                implicitWidth: root.minuteLineLength * root.scaleFactor
                implicitHeight: root.minuteLineSize * root.scaleFactor
                radius: implicitWidth / 2
                color: root.color
            }
        }
    }
}
