import QtQuick
import qs.src.design
import qs.src.design.components

// One day in the calendar widget's month grid. Ported from end4's DayCell.
Rectangle {
    id: root

    property int day: 0
    property bool currentMonth: true
    property bool isToday: false
    property bool bold: false

    implicitWidth: 28
    implicitHeight: 28
    radius: 14
    color: root.isToday ? Theme.colors.primary : "transparent"

    M3Text {
        anchors.centerIn: parent
        text: root.day
        font.pixelSize: 12
        font.weight: root.bold || root.isToday ? Font.Bold : Font.Normal
        color: root.isToday ? Theme.colors.onPrimary : Theme.colors.onSurface
        opacity: root.currentMonth ? 1.0 : 0.3
    }
}
