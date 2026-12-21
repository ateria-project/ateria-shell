pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design

// Port of end4's dateIndicator/DateIndicator: the border, rectangle and
// bubble date styles around the cookie dial.
Item {
    id: root

    property string style: "bubble"
    property color color: Theme.colors.onSecondaryContainer
    property real scaleFactor: 1

    property date now: new Date()
    property bool secondPrecision: false
    property real dateSquareSize: 64 * root.scaleFactor

    function mix(color1, color2, percentage) {
        return Qt.rgba(percentage * color1.r + (1 - percentage) * color2.r,
            percentage * color1.g + (1 - percentage) * color2.g,
            percentage * color1.b + (1 - percentage) * color2.b,
            percentage * color1.a + (1 - percentage) * color2.a);
    }

    // Rotating date around the border.
    Loader {
        anchors.fill: parent
        active: root.style === "border"
        visible: active
        sourceComponent: RotatingDate {
            color: root.color
            scaleFactor: root.scaleFactor
            now: root.now
            secondPrecision: root.secondPrecision
        }
    }

    // Rectangle date (only today's number) on the right side of the dial.
    Loader {
        id: rectLoader
        active: root.style === "rect"
        visible: active
        anchors {
            verticalCenter: parent.verticalCenter
            right: parent.right
            rightMargin: 10 * root.scaleFactor
        }
        sourceComponent: RectangleDate {
            scaleFactor: root.scaleFactor
            now: root.now
            color: root.mix(root.color, Theme.colors.secondaryContainer, 0.5)
            radius: Metrics.radiusMd
            implicitWidth: 45 * root.scaleFactor
            implicitHeight: 30 * root.scaleFactor
        }
    }

    // Bubble style: day of month.
    Loader {
        id: dayBubbleLoader
        active: root.style === "bubble"
        visible: active
        property real targetSize: root.dateSquareSize
        anchors {
            left: parent.left
            top: parent.top
        }
        sourceComponent: BubbleDate {
            implicitWidth: dayBubbleLoader.targetSize
            implicitHeight: dayBubbleLoader.targetSize
            isMonth: false
            targetSize: dayBubbleLoader.targetSize
            now: root.now
        }
    }

    // Bubble style: month.
    Loader {
        id: monthBubbleLoader
        active: root.style === "bubble"
        visible: active
        property real targetSize: root.dateSquareSize
        anchors {
            right: parent.right
            bottom: parent.bottom
        }
        sourceComponent: BubbleDate {
            implicitWidth: monthBubbleLoader.targetSize
            implicitHeight: monthBubbleLoader.targetSize
            isMonth: true
            targetSize: monthBubbleLoader.targetSize
            now: root.now
        }
    }
}
