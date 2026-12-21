pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design

// Port of end4's minuteMarks/MinuteMarks: selects dots, big numbers or the
// full line dial.
Item {
    id: root

    property color color: Theme.colors.onSecondaryContainer
    property string style: "full"
    property string dateStyle: "bubble"
    property real scaleFactor: 1

    // 12 dots
    Loader {
        anchors {
            fill: parent
            margins: 10 * root.scaleFactor
        }
        active: root.style === "dots"
        visible: active
        sourceComponent: MinuteDots {
            color: root.color
            margins: 12 * root.scaleFactor
            implicitSize: 12 * root.scaleFactor
        }
    }

    // 3-6-9-12 hour numbers
    Loader {
        anchors.fill: parent
        active: root.style === "numbers"
        visible: active
        sourceComponent: BigHourNumbers {
            numberSize: 80 * root.scaleFactor
            color: root.color
            margins: 10 * root.scaleFactor
            fontSize: 80
            scaleFactor: root.scaleFactor
        }
    }

    // Lines
    Loader {
        anchors {
            fill: parent
            margins: 10 * root.scaleFactor
        }
        active: root.style === "full"
        visible: active
        sourceComponent: MinuteLines {
            color: root.color
            margins: 12 * root.scaleFactor
            scaleFactor: root.scaleFactor
        }
    }
}
