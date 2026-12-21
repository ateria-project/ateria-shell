pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design
import qs.src.design.components

// Port of end4's dateIndicator/RectangleDate: today's day number in a pill.
Rectangle {
    id: root

    property date now: new Date()
    property real scaleFactor: 1

    M3Text {
        anchors.centerIn: parent
        color: Theme.colors.secondary
        text: Qt.locale().toString(root.now, "dd")
        font.family: Typography.displayFamily
        font.pixelSize: 20 * root.scaleFactor
        font.weight: 1000
    }
}
