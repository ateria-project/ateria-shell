pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design
import qs.src.design.components

// Port of end4's minuteMarks/BigHourNumbers: 3, 6, 9 and 12 around the dial.
Item {
    id: root

    property real numberSize: 80
    property real margins: 10
    property color color: Theme.colors.onSecondaryContainer
    property real scaleFactor: 1

    property int hours: 12
    property int numbers: 4
    property int fontSize: 80

    Repeater {
        model: root.numbers

        Item {
            id: numberItem
            required property int index
            rotation: 360 / root.numbers * (index + 1)
            anchors.fill: parent

            Item {
                implicitWidth: root.numberSize
                implicitHeight: implicitWidth
                anchors {
                    top: parent.top
                    horizontalCenter: parent.horizontalCenter
                    topMargin: root.margins
                }

                M3Text {
                    color: root.color
                    anchors.centerIn: parent
                    text: root.hours / root.numbers * (numberItem.index + 1)
                    rotation: -numberItem.rotation
                    font.family: Typography.displayFamily
                    font.pixelSize: root.fontSize * root.scaleFactor
                    font.weight: Font.Black
                }
            }
        }
    }
}
