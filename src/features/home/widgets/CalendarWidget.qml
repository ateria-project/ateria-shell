pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components
import "../components"

// Port of end4's CalendarWidget. end4 switches between four fixed card sizes
// through a resize handle; here the grid cell decides, so the same four
// layouts are selected from the available pixel size.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null

    readonly property int cardSpacing: 12
    readonly property bool compact: root.width < 200 || root.height < 150
    readonly property bool large: root.width >= 400 && root.height >= 280
    readonly property bool weekView: !root.compact && !root.large && root.height < 240

    property date today: new Date()
    property int monthShift: 0

    readonly property date viewingDate: {
        const date = new Date();
        date.setDate(1);
        date.setMonth(date.getMonth() + root.monthShift);
        return date;
    }
    readonly property var weeks: root.getMonthMatrix(root.viewingDate)

    Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: {
            const now = new Date();
            if (now.getDate() !== root.today.getDate()
                    || now.getMonth() !== root.today.getMonth()
                    || now.getFullYear() !== root.today.getFullYear())
                root.today = now;
        }
    }

    function getMonthMatrix(date): var {
        const year = date.getFullYear();
        const month = date.getMonth();
        const firstOfMonth = new Date(year, month, 1);
        const startOffset = (firstOfMonth.getDay() + 6) % 7;
        const daysInMonth = new Date(year, month + 1, 0).getDate();
        const daysInPrevMonth = new Date(year, month, 0).getDate();

        const cells = [];
        for (let index = 0; index < startOffset; index++)
            cells.push({ day: daysInPrevMonth - startOffset + index + 1, currentMonth: false, isToday: false });

        for (let day = 1; day <= daysInMonth; day++) {
            const isToday = root.monthShift === 0
                && day === root.today.getDate()
                && month === root.today.getMonth()
                && year === root.today.getFullYear();
            cells.push({ day: day, currentMonth: true, isToday: isToday });
        }

        let nextDay = 1;
        while (cells.length < 42)
            cells.push({ day: nextDay++, currentMonth: false, isToday: false });

        const weeks = [];
        for (let index = 0; index < cells.length; index += 7)
            weeks.push(cells.slice(index, index + 7));
        return weeks;
    }

    function getCurrentWeek(): var {
        const matrix = root.getMonthMatrix(root.viewingDate);
        for (const week of matrix) {
            if (week.some(cell => cell.isToday))
                return week;
        }
        return matrix[0];
    }

    WidgetCard {
        anchors.fill: parent

        Loader {
            anchors.fill: parent
            sourceComponent: root.compact
                ? compactContent
                : root.large
                    ? largeContent
                    : root.weekView ? weekContent : monthContent
        }

        // Smallest card: month pill plus the day number.
        Component {
            id: compactContent

            Item {
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: parent.height * 0.35
                        color: Theme.colors.primary
                        topLeftRadius: 30
                        topRightRadius: 30

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 4

                            M3Text {
                                text: root.today.toLocaleDateString(Qt.locale(), "MMM").toUpperCase()
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: Theme.colors.onPrimary
                            }

                            M3Text {
                                text: root.today.toLocaleDateString(Qt.locale(), "ddd").toUpperCase()
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: Theme.colors.onPrimary
                                opacity: 0.7
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        M3Text {
                            anchors.centerIn: parent
                            text: root.today.getDate()
                            font.pixelSize: 60
                            font.weight: Font.Bold
                            color: Theme.colors.onPrimaryContainer
                        }
                    }
                }
            }
        }

        // Wide and short: the current week.
        Component {
            id: weekContent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                Rectangle {
                    Layout.leftMargin: 3
                    implicitHeight: 28
                    implicitWidth: weekMonthText.implicitWidth + 20
                    radius: height / 2
                    color: Theme.colors.primary

                    M3Text {
                        id: weekMonthText

                        anchors.centerIn: parent
                        text: root.today.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.colors.onPrimary
                    }
                }

                Grid {
                    columns: 7
                    rowSpacing: 4
                    columnSpacing: 0
                    Layout.fillWidth: true
                    Layout.topMargin: 4

                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                        delegate: Item {
                            required property string modelData

                            implicitWidth: (root.width - 28) / 7
                            implicitHeight: 20

                            M3Text {
                                anchors.centerIn: parent
                                text: modelData
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: Theme.colors.onPrimaryContainer
                                opacity: 0.5
                            }
                        }
                    }

                    Repeater {
                        model: root.getCurrentWeek()

                        delegate: Item {
                            required property var modelData

                            implicitWidth: (root.width - 28) / 7
                            implicitHeight: 28

                            Rectangle {
                                anchors.centerIn: parent
                                width: 28
                                height: 28
                                radius: 14
                                color: modelData.isToday ? Theme.colors.primary : "transparent"

                                M3Text {
                                    anchors.centerIn: parent
                                    text: modelData.day
                                    font.pixelSize: 12
                                    font.weight: modelData.isToday ? Font.Bold : Font.Normal
                                    color: modelData.isToday
                                        ? Theme.colors.onPrimary
                                        : Theme.colors.onPrimaryContainer
                                    opacity: modelData.currentMonth ? 1.0 : 0.3
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }

        // Standard card: navigable month grid.
        Component {
            id: monthContent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    M3Text {
                        Layout.fillWidth: true
                        font.pixelSize: 16
                        font.weight: Font.Medium
                        color: Theme.colors.onPrimaryContainer
                        text: root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                    }

                    Rectangle {
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 13
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.colors.primary

                        M3Icon {
                            anchors.centerIn: parent
                            name: "chevron_left"
                            size: 16
                            color: Theme.colors.onPrimaryContainer
                        }

                        TapHandler {
                            onTapped: root.monthShift--
                        }
                    }

                    Rectangle {
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 13
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.colors.primary

                        M3Icon {
                            anchors.centerIn: parent
                            name: "chevron_right"
                            size: 16
                            color: Theme.colors.onPrimaryContainer
                        }

                        TapHandler {
                            onTapped: root.monthShift++
                        }
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4

                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                        delegate: M3Text {
                            required property string modelData

                            Layout.preferredWidth: 28
                            horizontalAlignment: Text.AlignHCenter
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.colors.onPrimaryContainer
                            opacity: 0.6
                            text: modelData
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: Qt.rgba(Theme.colors.surface.r, Theme.colors.surface.g,
                        Theme.colors.surface.b, 0.2)
                    radius: 22

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: -3

                        Repeater {
                            model: root.weeks

                            delegate: RowLayout {
                                required property var modelData

                                spacing: 4

                                Repeater {
                                    model: parent.modelData

                                    delegate: CalendarDayCell {
                                        required property var modelData

                                        day: modelData.day
                                        currentMonth: modelData.currentMonth
                                        isToday: modelData.isToday
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Large card: today's date beside a full month grid.
        Component {
            id: largeContent

            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 16

                ColumnLayout {
                    Layout.preferredWidth: 110
                    Layout.fillHeight: true
                    spacing: 2

                    MaterialShapeIcon {
                        wrappedShape: "Gem"
                        color: Theme.colors.primary
                        symbolColor: Theme.colors.onPrimary
                        symbolName: "calendar_month"
                        iconSize: 22
                        filled: true
                        padding: 6
                        implicitWidth: 44
                        implicitHeight: 44
                    }

                    Item { Layout.fillHeight: true }

                    M3Text {
                        text: root.today.toLocaleDateString(Qt.locale(), "MMMM").toUpperCase()
                        font.pixelSize: 16
                        font.weight: Font.Bold
                        color: Theme.colors.onPrimaryContainer
                        opacity: 0.6
                    }

                    M3Text {
                        text: root.today.toLocaleDateString(Qt.locale(), "dddd")
                        font.pixelSize: 19
                        font.weight: Font.DemiBold
                        color: Theme.colors.onPrimaryContainer
                        opacity: 0.8
                    }

                    M3Text {
                        text: root.today.getDate()
                        font.pixelSize: 66
                        font.weight: Font.Bold
                        color: Theme.colors.primary
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: Qt.rgba(Theme.colors.surface.r, Theme.colors.surface.g,
                        Theme.colors.surface.b, 0.2)
                    radius: 22

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 4

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 10
                            spacing: 4

                            Repeater {
                                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                                delegate: M3Text {
                                    required property string modelData

                                    Layout.preferredWidth: 24
                                    horizontalAlignment: Text.AlignHCenter
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: Theme.colors.onPrimaryContainer
                                    opacity: 0.6
                                    text: modelData
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillHeight: true
                            Layout.alignment: Qt.AlignHCenter
                            spacing: -3

                            Repeater {
                                model: root.getMonthMatrix(root.today)

                                delegate: RowLayout {
                                    required property var modelData

                                    spacing: 4

                                    Repeater {
                                        model: parent.modelData

                                        delegate: CalendarDayCell {
                                            required property var modelData

                                            day: modelData.day
                                            currentMonth: modelData.currentMonth
                                            isToday: modelData.currentMonth
                                                && modelData.day === root.today.getDate()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
