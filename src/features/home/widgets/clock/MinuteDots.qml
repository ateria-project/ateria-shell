pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design

// Port of end4's minuteMarks/Dots.
Item {
    id: root

    property real implicitSize: 12
    property real margins: 10
    property color color: Theme.colors.onSecondaryContainer

    Repeater {
        model: 12

        Item {
            required property int index
            anchors.fill: parent
            rotation: 360 / 12 * index

            Rectangle {
                anchors {
                    left: parent.left
                    verticalCenter: parent.verticalCenter
                    leftMargin: root.margins
                }
                implicitWidth: root.implicitSize
                implicitHeight: implicitWidth
                radius: implicitWidth / 2
                color: root.color
            }
        }
    }
}
