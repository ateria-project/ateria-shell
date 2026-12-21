pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components
import qs.src.services.power
import qs.src.services.weather
import "../../components"
import "ClockConfig.js" as ClockConfig
import "ClockFormat.js" as ClockFormat

// Port of end4's DailyClock: four editorial date/weather/greeting layouts.
// end4 sizes them freely on the wallpaper; here each variant is uniformly
// scaled into the grid cell so the fixed type scale keeps its proportions.
Item {
    id: root

    property date now: new Date()
    property var config: ({})
    property color colText: Theme.colors.onSurface

    readonly property string timeFormat: ClockConfig.text(root.config, "timeFormat", "hh:mm")
    readonly property string variant: ClockConfig.text(root.config, "dailyVariant", "badge")
    readonly property string greeting: {
        const hour = root.now.getHours();
        if (hour < 6)
            return qsTr("Good night");
        if (hour < 12)
            return qsTr("Good morning");
        if (hour < 19)
            return qsTr("Good afternoon");
        return qsTr("Good evening");
    }
    // end4 reads temperature, humidity and wind from Weather.data; the target
    // WeatherService exposes temperature and condition only.
    readonly property string weatherLine: WeatherService.hasData
        ? qsTr("Currently %1, %2.").arg(WeatherService.temperatureText).arg(WeatherService.conditionText)
        : ""
    readonly property string batteryLine: PowerService.hasBattery
        ? qsTr("Battery %1% left").arg(PowerService.percentageRounded)
        : ""
    readonly property string weatherIcon: ClockFormat.weatherIcon(WeatherService.weatherCode,
        WeatherService.nightNow)

    function fitScale(item) {
        const itemWidth = Math.max(1, item.implicitWidth);
        const itemHeight = Math.max(1, item.implicitHeight);
        return Math.max(0.2, Math.min(1.5, Math.min(root.width / itemWidth, root.height / itemHeight)));
    }

    component Txt: ClockText {
        Layout.fillWidth: false
        Layout.alignment: Qt.AlignVCenter
        color: root.colText
    }

    component Rule: Rectangle {
        implicitWidth: 90
        implicitHeight: 2
        color: root.colText
        opacity: 0.6
    }

    component TimePill: Rectangle {
        implicitWidth: timeLabel.implicitWidth + 56
        implicitHeight: 52
        radius: height / 2
        color: Theme.colors.secondaryContainer

        ClockText {
            id: timeLabel
            anchors.centerIn: parent
            text: Qt.locale().toString(root.now, root.timeFormat)
            color: Theme.colors.onSecondaryContainer
            font.pixelSize: 19
            font.weight: 600
        }
    }

    // Badge: shaped weather icon, big day number, greeting and status pills.
    ColumnLayout {
        id: badge
        anchors.centerIn: parent
        visible: root.variant === "badge"
        scale: root.fitScale(badge)
        spacing: 14

        MaterialShapeIcon {
            Layout.preferredWidth: 130
            Layout.preferredHeight: 130
            wrappedShape: "Cookie12Sided"
            color: Theme.colors.secondaryContainer
            symbolColor: Theme.colors.onSecondaryContainer
            symbolName: root.weatherIcon
            iconSize: 64
            filled: true
            padding: 20
            implicitWidth: 130
            implicitHeight: 130
        }

        RowLayout {
            spacing: 10

            Txt {
                text: Qt.locale().toString(root.now, "dd")
                font.pixelSize: 64
                font.weight: 500
            }

            ColumnLayout {
                spacing: -4

                Txt {
                    text: Qt.locale().toString(root.now, "ddd")
                    font.pixelSize: 20
                }

                Txt {
                    text: Qt.locale().toString(root.now, "MMMM")
                    font.pixelSize: 20
                }
            }
        }

        Txt {
            text: root.greeting
            font.pixelSize: 38
            font.weight: 300
        }

        ColumnLayout {
            Layout.maximumWidth: 320
            spacing: 4
            visible: root.weatherLine.length > 0

            Txt {
                text: WeatherService.conditionText
                font.pixelSize: 19
                font.weight: 500
            }

            Txt {
                Layout.preferredWidth: 320
                text: root.weatherLine
                wrapMode: Text.WordWrap
                font.pixelSize: 16
            }
        }

        RowLayout {
            spacing: 10

            MaterialShapeIcon {
                wrappedShape: "Cookie9Sided"
                color: Theme.colors.primaryContainer
                symbolColor: Theme.colors.onPrimaryContainer
                symbolName: root.weatherIcon
                iconSize: 22
                filled: true
                padding: 10
                implicitWidth: 52
                implicitHeight: 52
            }

            TimePill {}
        }
    }

    // Morning: italic greeting, today's sentence, battery and a spaced time.
    ColumnLayout {
        id: morning
        anchors.centerIn: parent
        visible: root.variant === "morning"
        scale: root.fitScale(morning)
        spacing: 10

        Txt {
            text: root.greeting
            font.pixelSize: 56
            font.weight: 300
            font.italic: true
            font.family: "cursive"
        }

        Txt {
            Layout.preferredWidth: 300
            Layout.fillWidth: false
            wrapMode: Text.WordWrap
            text: qsTr("Today, it's %1 %2 of %3 with %4")
                .arg(Qt.locale().toString(root.now, "dddd"))
                .arg(Qt.locale().toString(root.now, "d"))
                .arg(Qt.locale().toString(root.now, "MMMM"))
                .arg(WeatherService.conditionText).toUpperCase()
            font.pixelSize: 26
            font.weight: 700
        }

        Rule {}

        Txt {
            visible: root.batteryLine.length > 0
            text: root.batteryLine
            font.pixelSize: 15
        }

        RowLayout {
            spacing: 10

            MaterialShapeIcon {
                Layout.alignment: Qt.AlignVCenter
                wrappedShape: "Cookie9Sided"
                color: Theme.colors.primaryContainer
                symbolColor: Theme.colors.onPrimaryContainer
                symbolName: "schedule"
                iconSize: 16
                filled: true
                padding: 6
                implicitWidth: 28
                implicitHeight: 28
            }

            Txt {
                text: Qt.locale().toString(root.now, root.timeFormat).split("").join(" ").toUpperCase()
                font.pixelSize: 19
                font.weight: 600
                font.letterSpacing: 3
            }
        }
    }

    // Script: cursive weekday headline with a date pill.
    ColumnLayout {
        id: script
        anchors.centerIn: parent
        visible: root.variant === "script"
        scale: root.fitScale(script)
        spacing: 12

        RowLayout {
            spacing: 10

            MaterialShapeIcon {
                Layout.alignment: Qt.AlignVCenter
                wrappedShape: "Cookie9Sided"
                color: Theme.colors.secondaryContainer
                symbolColor: Theme.colors.onSecondaryContainer
                symbolName: "schedule"
                iconSize: 22
                filled: true
                padding: 8
                implicitWidth: 40
                implicitHeight: 40
            }

            Txt {
                text: Qt.locale().toString(root.now, root.timeFormat)
                font.pixelSize: 28
                font.weight: 600
            }
        }

        Txt {
            text: Qt.locale().toString(root.now, "dddd") + "."
            color: Theme.colors.primary
            font.pixelSize: 84
            font.italic: true
            font.weight: 400
            font.family: "cursive"
        }

        Rectangle {
            implicitWidth: dateLabel.implicitWidth + 28
            implicitHeight: 32
            radius: Metrics.radiusMd
            color: Theme.colors.secondaryContainer

            M3Text {
                id: dateLabel
                anchors.centerIn: parent
                text: Qt.locale().toString(root.now, "MMM. dd, yyyy")
                color: Theme.colors.onSecondaryContainer
                font.pixelSize: 15
            }
        }

        Txt {
            Layout.preferredWidth: 300
            Layout.fillWidth: false
            visible: root.weatherLine.length > 0
            wrapMode: Text.WordWrap
            text: root.weatherLine
            font.pixelSize: 16
        }
    }

    // Bold: a solid primary card with oversized month type.
    Rectangle {
        id: bold
        anchors.centerIn: parent
        visible: root.variant === "bold"
        scale: root.fitScale(bold)
        implicitWidth: 300
        implicitHeight: boldColumn.implicitHeight + 48
        radius: 30
        color: Theme.colors.primary

        ColumnLayout {
            id: boldColumn
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                margins: 24
            }
            spacing: 0

            M3Text {
                text: Qt.locale().toString(root.now, "dd")
                color: Theme.colors.onPrimary
                font.pixelSize: 16
                font.weight: 700
            }

            M3Text {
                text: Qt.locale().toString(root.now, "MMM") + "."
                color: Theme.colors.onPrimary
                font.pixelSize: 96
                font.weight: 900
            }

            M3Text {
                text: qsTr("Today's %1").arg(Qt.locale().toString(root.now, "dddd"))
                color: Theme.colors.onPrimary
                font.pixelSize: 19
                font.weight: 700
            }

            M3Text {
                text: WeatherService.temperatureText + " " + WeatherService.conditionText
                color: Theme.colors.onPrimary
                opacity: 0.8
                font.pixelSize: 15
            }

            RowLayout {
                spacing: 12

                M3Text {
                    text: Qt.locale().toString(root.now, root.timeFormat)
                    color: Theme.colors.onPrimary
                    opacity: 0.8
                    font.pixelSize: 15
                }

                Rectangle {
                    implicitWidth: 40
                    implicitHeight: 2
                    color: Theme.colors.onPrimary
                }
            }
        }
    }
}
