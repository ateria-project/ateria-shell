pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design
import qs.src.design.components
import "../../components"

// Port of end4's dateIndicator/BubbleDate: a shaped day or month bubble.
Item {
    id: root

    property bool isMonth: false
    property real targetSize: 0
    property date now: new Date()
    property alias text: bubbleText.text

    readonly property real scaleFactor: root.targetSize / 64

    text: Qt.locale().toString(root.now, root.isMonth ? "MM" : "d")

    MaterialShape {
        id: bubble
        z: 5
        shapeName: root.isMonth ? "Pill" : "Pentagon"
        anchors.centerIn: parent
        color: root.isMonth ? Theme.colors.secondaryContainer : Theme.colors.tertiaryContainer
        implicitSize: root.targetSize
    }

    M3Text {
        id: bubbleText
        z: 6
        anchors.centerIn: parent
        color: root.isMonth ? Theme.colors.onSecondaryContainer : Theme.colors.onTertiaryContainer
        font.family: Typography.displayFamily
        font.pixelSize: 30 * root.scaleFactor
        font.weight: Font.Black
    }
}
