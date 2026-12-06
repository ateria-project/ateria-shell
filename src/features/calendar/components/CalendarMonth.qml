import QtQuick
import QtQuick.Templates as T
import qs.src.design.components
import qs.src.design

Item {
    id: root

    property date monthDate: new Date()
    property date selectedDate: new Date()
    property date today: new Date()
    property var eventDates: []
    property var eventsByDate: ({})

    signal dateClicked(date value)

    // Month changes slide vertically and fade the new grid in from the direction
    // of travel: the next month rises from below, the previous one drops from above.
    property date previousMonth: new Date()
    property bool ready: false
    property int slideDirection: 1
    property real pageOffset: 0
    property real pageOpacity: 1
    readonly property real slideDistance: Math.max(18, Math.min(40, root.height * 0.12))

    function sameDate(a, b) {
        return a && b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function sameMonth(a, b) {
        return a && b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth();
    }

    function dateKey(value) {
        if (!value)
            return "";
        const month = value.getMonth() + 1;
        const day = value.getDate();
        return String(value.getFullYear())
            + "-" + (month < 10 ? "0" + String(month) : String(month))
            + "-" + (day < 10 ? "0" + String(day) : String(day));
    }

    readonly property var daysModel: {
        const d = root.monthDate || new Date();
        const year = d.getFullYear();
        const month = d.getMonth();
        const firstDay = new Date(year, month, 1);
        const startDayOfWeek = firstDay.getDay(); // 0 (Sun) to 6 (Sat)
        const arr = [];
        for (let i = 0; i < 42; ++i) {
            arr.push(new Date(year, month, 1 - startDayOfWeek + i));
        }
        return arr;
    }

    function animateMonthChange(): void {
        if (!root.ready)
            return;
        if (root.sameMonth(root.monthDate, root.previousMonth))
            return;

        const nextTime = root.monthDate.getTime();
        root.slideDirection = nextTime > root.previousMonth.getTime() ? 1 : -1;
        root.previousMonth = new Date(nextTime);
        monthEnter.restart();
    }

    Component.onCompleted: {
        root.previousMonth = new Date(root.monthDate.getTime());
        root.ready = true;
    }

    onMonthDateChanged: root.animateMonthChange()

    ParallelAnimation {
        id: monthEnter

        NumberAnimation {
            target: root
            property: "pageOffset"
            from: root.slideDirection * root.slideDistance
            to: 0
            duration: Motion.scaledDuration(260)
            easing.type: Motion.easingStandardDecelerate
            easing.bezierCurve: Motion.standardDecelerateCurve
        }

        NumberAnimation {
            target: root
            property: "pageOpacity"
            from: 0
            to: 1
            duration: Motion.scaledDuration(180)
            easing.type: Motion.easingStandard
            easing.bezierCurve: Motion.standardCurve
        }
    }

    Item {
        id: monthViewport

        anchors.fill: parent
        clip: true

        Grid {
            id: monthGrid

            width: root.width
            height: root.height
            y: root.pageOffset
            opacity: root.pageOpacity
            columns: 7
            rows: 6

            Repeater {
                model: root.daysModel
                delegate: T.AbstractButton {
                    id: dayCell

                    required property var modelData
                    required property int index

                    width: root.width / 7
                    height: root.height / 6
                    onClicked: root.dateClicked(dayCell.modelData)

                    readonly property bool isToday: root.sameDate(dayCell.modelData, root.today)
                    readonly property bool isSelected: root.sameDate(dayCell.modelData, root.selectedDate)
                    readonly property bool isCurrentMonth: dayCell.modelData
                        && dayCell.modelData.getFullYear() === root.monthDate.getFullYear()
                        && dayCell.modelData.getMonth() === root.monthDate.getMonth()
                    readonly property var dayEvents: {
                        const key = root.dateKey(dayCell.modelData);
                        return key.length > 0 && root.eventsByDate[key]
                            ? root.eventsByDate[key] : [];
                    }
                    readonly property int eventCount: dayCell.dayEvents.length

                    background: Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(32, dayCell.width - 4)
                        height: Math.min(36, dayCell.height - 4)
                        radius: width / 2
                        scale: dayCell.down ? 0.9
                            : (dayCell.isSelected || dayCell.isToday || dayCell.hovered ? 1 : 0.82)
                        color: {
                            if (dayCell.isToday)
                                return dayCell.isCurrentMonth ? Theme.scheme.primary : "transparent";
                            if (dayCell.isSelected)
                                return Theme.scheme.surfaceContainerHighest;
                            if (dayCell.down)
                                return Theme.scheme.surfaceContainerHigh;
                            if (dayCell.hovered)
                                return Theme.scheme.surfaceContainer;
                            return "transparent";
                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: Motion.scaledDuration(150)
                            }
                        }
                    }

                    contentItem: Item {
                        M3Text {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: dayCell.eventCount > 0 ? -3 : 0
                            text: dayCell.modelData ? dayCell.modelData.getDate() : ""
                            font.pixelSize: 14
                            font.weight: dayCell.isToday || dayCell.isSelected ? Font.Medium : Font.Normal
                            opacity: dayCell.isCurrentMonth ? 1.0 : 0.28
                            color: {
                                if (dayCell.isToday)
                                    return dayCell.isCurrentMonth ? Theme.scheme.onPrimary : Theme.scheme.onSurface;
                                if (!dayCell.isCurrentMonth)
                                    return Theme.scheme.onSurfaceVariant;
                                return Theme.scheme.onSurface;
                            }
                        }

                        Row {
                            visible: dayCell.eventCount > 0
                            anchors {
                                horizontalCenter: parent.horizontalCenter
                                bottom: parent.bottom
                                bottomMargin: 2
                            }
                            spacing: 2

                            Repeater {
                                model: Math.min(3, dayCell.eventCount)

                                delegate: Rectangle {
                                    required property int index

                                    width: 3
                                    height: 3
                                    radius: 1.5
                                    color: dayCell.isToday
                                        ? Theme.scheme.onPrimary
                                        : (dayCell.dayEvents[index]?.kind === "local"
                                            ? Theme.scheme.tertiary
                                            : Theme.scheme.primary)
                                    opacity: dayCell.isCurrentMonth ? 1 : 0.28
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
