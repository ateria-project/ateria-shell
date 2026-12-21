pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components
import qs.src.services.weather
import "../../components"

// Port of end4's weather widget. end4 switches between five fixed card sizes
// with a resize handle; here the grid cell decides, so the same five layouts
// (1x1, 1x2, 2x2, 1x3, 2x3) are selected from the available pixel size.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null

    // end4 snap sizes: widths 132 / 276 / 420, heights 120 / 252.
    readonly property real cardSpacing: 12
    readonly property real singleWidth: 132
    readonly property real cardHeight: 120
    readonly property real doubleHeight: root.cardHeight * 2 + root.cardSpacing
    readonly property real widthMid1: (root.singleWidth + root.singleWidth * 2 + root.cardSpacing) / 2
    readonly property real widthMid2: (root.singleWidth * 2 + root.cardSpacing + root.singleWidth * 3 + root.cardSpacing * 2) / 2
    readonly property real heightMid: (root.cardHeight + root.doubleHeight) / 2
    readonly property bool tall: root.height >= root.heightMid && root.width >= root.widthMid1
    readonly property string autoSizeMode: root.tall
        ? (root.width >= root.widthMid2 ? "2x3" : "2x2")
        : (root.width < root.widthMid1 ? "1x1" : (root.width < root.widthMid2 ? "1x2" : "1x3"))
    readonly property string sizeMode: {
        const override = String(root.widgetConfig["layout"] ?? "auto");
        return ["1x1", "1x2", "2x2", "1x3", "2x3"].indexOf(override) >= 0
            ? override
            : root.autoSizeMode;
    }

    // --- Adapted weather data ------------------------------------------------
    // WeatherService exposes open-meteo fields instead of end4's OpenWeather
    // snapshot. Humidity, wind and visibility have no target equivalent, so
    // those chips keep the source's "--" placeholder.

    readonly property bool hasData: WeatherService.hasData
    readonly property string temperatureLabel: root.hasData
        ? WeatherService.displayTemperatureText + WeatherService.unitLabel
        : "--°"
    readonly property string cityLabel: {
        const short = String(WeatherService.resolvedLocationName ?? "");
        if (short.length > 0)
            return short;
        const full = String(WeatherService.resolvedLocation ?? "");
        return full.length > 0 ? full : "--";
    }
    readonly property string descriptionLabel: root.hasData
        ? WeatherService.displayConditionText
        : "--"
    readonly property string feelsLikeLabel: root.hasData
        ? WeatherService.displayFeelsLikeText + WeatherService.unitLabel
        : "--"
    readonly property var currentHour: WeatherService.displayHourly.length > 0
        ? WeatherService.displayHourly[0]
        : null
    readonly property string humidityLabel: WeatherService.humidityText.length > 0
        ? WeatherService.humidityText : "--"
    readonly property string rainLabel: root.currentHour
        && Number.isFinite(Number(root.currentHour.precipitation))
        ? Math.round(Number(root.currentHour.precipitation)) + "%"
        : "--"
    readonly property string windLabel: WeatherService.windText.length > 0
        ? WeatherService.windText : "--"
    readonly property string visibilityLabel: WeatherService.visibilityText.length > 0
        ? WeatherService.visibilityText : "--"
    readonly property string sunriseLabel: root.timeLabel(WeatherService.sunriseTime)
    readonly property string sunsetLabel: root.timeLabel(WeatherService.sunsetTime)
    readonly property string weatherIcon: root.weatherIconName(
        WeatherService.displayCode, WeatherService.displayIsDay)

    function timeLabel(value): string {
        if (!value)
            return "--";
        const date = value instanceof Date ? value : new Date(value);
        return Number.isFinite(date.getTime())
            ? Qt.formatDateTime(date, "h:mm AP")
            : "--";
    }

    // WMO weather codes (open-meteo) mapped onto the Material Symbols names
    // end4 used for its OpenWeather icon table.
    function weatherIconName(code, isDay): string {
        const value = Number(code);
        if (!Number.isFinite(value) || value < 0)
            return isDay ? "clear_day" : "clear_night";
        if (value === 0 || value === 1)
            return isDay ? "clear_day" : "clear_night";
        if (value === 2)
            return isDay ? "partly_cloudy_day" : "partly_cloudy_night";
        if (value === 3)
            return "cloud";
        if (value === 45 || value === 48)
            return "foggy";
        if (value >= 51 && value <= 57)
            return "rainy";
        if (value >= 61 && value <= 65)
            return "rainy";
        if (value === 66 || value === 67)
            return "weather_hail";
        if (value === 71 || value === 77)
            return "cloudy_snowing";
        if (value === 73)
            return "snowing";
        if (value === 75)
            return "snowing_heavy";
        if (value >= 80 && value <= 82)
            return "rainy";
        if (value === 85)
            return "snowing";
        if (value === 86)
            return "snowing_heavy";
        if (value === 95)
            return "thunderstorm";
        if (value >= 96)
            return "weather_hail";
        return "cloud";
    }

    WidgetCard {
        anchors.fill: parent
        backgroundMode: "solid"
        tintOpacity: 1

        Loader {
            anchors.fill: parent
            sourceComponent: {
                if (root.sizeMode === "1x1")
                    return oneByOneContent;
                if (root.sizeMode === "1x2")
                    return oneByTwoContent;
                if (root.sizeMode === "2x2")
                    return twoByTwoContent;
                if (root.sizeMode === "2x3")
                    return twoByThreeContent;
                return oneByThreeContent;
            }
        }

        // 1x1
        Component {
            id: oneByOneContent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: -4

                MaterialShapeIcon {
                    Layout.alignment: Qt.AlignRight
                    wrappedShape: "Cookie12Sided"
                    color: Theme.colors.primary
                    symbolColor: Theme.colors.onPrimary
                    symbolName: root.weatherIcon
                    iconSize: 18
                    filled: true
                    padding: 6
                    implicitWidth: 34
                    implicitHeight: 34
                }

                Item { Layout.fillHeight: true }

                M3Text {
                    text: root.temperatureLabel
                    font.pixelSize: 23
                    font.weight: Font.Bold
                    color: Theme.colors.onPrimaryContainer
                }

                M3Text {
                    Layout.fillWidth: true
                    text: root.cityLabel
                    font.pixelSize: 15
                    color: Theme.colors.onPrimaryContainer
                    opacity: 0.6
                    elide: Text.ElideRight
                }
            }
        }

        // 1x2
        Component {
            id: oneByTwoContent

            RowLayout {
                anchors.fill: parent
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 100
                    Layout.fillHeight: true
                    Layout.topMargin: 10
                    Layout.bottomMargin: 10
                    Layout.leftMargin: 10
                    radius: 24
                    color: Qt.rgba(Theme.colors.surface.r, Theme.colors.surface.g,
                        Theme.colors.surface.b, 0.25)

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 0

                        MaterialShapeIcon {
                            Layout.topMargin: 6
                            Layout.alignment: Qt.AlignHCenter
                            wrappedShape: "Cookie12Sided"
                            color: Theme.colors.primary
                            symbolColor: Theme.colors.onPrimary
                            symbolName: root.weatherIcon
                            iconSize: 26
                            filled: true
                            padding: 10
                            implicitWidth: 50
                            implicitHeight: 50
                        }

                        M3Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.temperatureLabel
                            font.pixelSize: 24
                            font.weight: Font.Bold
                            color: Theme.colors.onPrimaryContainer
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: 12
                    Layout.bottomMargin: 12
                    Layout.rightMargin: 14
                    spacing: 0

                    M3Text {
                        Layout.fillWidth: true
                        text: root.cityLabel
                        font.pixelSize: 16
                        font.weight: Font.Bold
                        color: Theme.colors.onPrimaryContainer
                        elide: Text.ElideRight
                    }

                    M3Text {
                        Layout.fillWidth: true
                        text: root.descriptionLabel
                        font.pixelSize: 12
                        color: Theme.colors.onPrimaryContainer
                        opacity: 0.65
                        elide: Text.ElideRight
                    }

                    Item { Layout.fillHeight: true }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.bottomMargin: -2
                        columns: 2
                        rowSpacing: 6
                        columnSpacing: 6

                        WeatherMetric {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            icon: "humidity_mid"
                            value: root.humidityLabel
                            iconSize: 16
                            valueSize: 12
                        }

                        WeatherMetric {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            icon: "rainy"
                            value: root.rainLabel
                            iconSize: 16
                            valueSize: 12
                        }
                    }
                }
            }
        }

        // 2x2
        Component {
            id: twoByTwoContent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    MaterialShapeIcon {
                        Layout.alignment: Qt.AlignVCenter
                        wrappedShape: "Cookie12Sided"
                        color: Theme.colors.primary
                        symbolColor: Theme.colors.onPrimary
                        symbolName: root.weatherIcon
                        iconSize: 24
                        filled: true
                        padding: 10
                        implicitWidth: 48
                        implicitHeight: 48
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: -2

                        M3Text {
                            text: root.temperatureLabel
                            font.pixelSize: 30
                            font.weight: Font.Bold
                            color: Theme.colors.primary
                        }

                        M3Text {
                            Layout.fillWidth: true
                            text: root.descriptionLabel
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: Theme.colors.onPrimaryContainer
                            opacity: 0.6
                            elide: Text.ElideRight
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    M3Icon {
                        name: "location_on"
                        size: 16
                        color: Theme.colors.primary
                        opacity: 0.7
                    }

                    M3Text {
                        Layout.fillWidth: true
                        text: root.cityLabel
                        font.pixelSize: 15
                        font.weight: Font.Medium
                        color: Theme.colors.onPrimaryContainer
                        opacity: 0.7
                        elide: Text.ElideRight
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 2
                    rowSpacing: 6
                    columnSpacing: 6

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        icon: "humidity_mid"
                        label: qsTr("Humidity")
                        value: root.humidityLabel
                        iconSize: 16
                        valueSize: 15
                        contentMargins: 8
                        contentSpacing: 6
                    }

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        icon: "rainy"
                        label: qsTr("Rain")
                        value: root.rainLabel
                        iconSize: 16
                        valueSize: 15
                        contentMargins: 8
                        contentSpacing: 6
                    }

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        icon: "air"
                        label: qsTr("Wind")
                        value: root.windLabel
                        iconSize: 16
                        valueSize: 15
                        contentMargins: 8
                        contentSpacing: 6
                    }

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        icon: "visibility"
                        label: qsTr("Visibility")
                        value: root.visibilityLabel
                        iconSize: 16
                        valueSize: 15
                        contentMargins: 8
                        contentSpacing: 6
                    }
                }
            }
        }

        // 1x3
        Component {
            id: oneByThreeContent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    M3Text {
                        Layout.alignment: Qt.AlignTop
                        text: root.temperatureLabel
                        font.pixelSize: 40
                        font.weight: Font.Bold
                        color: Theme.colors.primary
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: -2

                        M3Text {
                            text: root.descriptionLabel
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            color: Theme.colors.onPrimaryContainer
                            elide: Text.ElideRight
                        }

                        M3Text {
                            text: root.cityLabel
                            font.pixelSize: 15
                            color: Theme.colors.onPrimaryContainer
                            opacity: 0.6
                            elide: Text.ElideRight
                        }
                    }

                    Item { Layout.fillWidth: true }

                    MaterialShapeIcon {
                        Layout.topMargin: -5
                        Layout.alignment: Qt.AlignVCenter
                        wrappedShape: "Cookie12Sided"
                        color: Theme.colors.primary
                        symbolColor: Theme.colors.onPrimary
                        symbolName: root.weatherIcon
                        iconSize: 24
                        filled: true
                        padding: 10
                        implicitWidth: 50
                        implicitHeight: 50
                    }
                }

                Item { Layout.fillHeight: true }

                GridLayout {
                    Layout.topMargin: -6
                    Layout.fillWidth: true
                    columns: 4
                    rowSpacing: 6
                    columnSpacing: 6

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        icon: "humidity_mid"
                        value: root.humidityLabel
                        iconSize: 16
                        valueSize: 12
                    }

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        icon: "rainy"
                        value: root.rainLabel
                        iconSize: 16
                        valueSize: 12
                    }

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        icon: "air"
                        value: root.windLabel
                        iconSize: 16
                        valueSize: 12
                    }

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        icon: "visibility"
                        value: root.visibilityLabel
                        iconSize: 16
                        valueSize: 12
                    }
                }
            }
        }

        // 2x3
        Component {
            id: twoByThreeContent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 0

                        M3Text {
                            text: root.temperatureLabel
                            font.pixelSize: 42
                            font.weight: Font.Bold
                            color: Theme.colors.primary
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            M3Icon {
                                name: "location_on"
                                size: 12
                                color: Theme.colors.primary
                                opacity: 0.7
                            }

                            M3Text {
                                Layout.fillWidth: true
                                text: root.cityLabel
                                font.pixelSize: 15
                                font.weight: Font.Medium
                                color: Theme.colors.onPrimaryContainer
                                opacity: 0.7
                                elide: Text.ElideRight
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.topMargin: -16
                        spacing: 2

                        M3Text {
                            text: root.descriptionLabel
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            color: Theme.colors.onPrimaryContainer
                            elide: Text.ElideRight
                        }

                        M3Text {
                            text: qsTr("Feels like %1").arg(root.feelsLikeLabel)
                            font.pixelSize: 12
                            color: Theme.colors.onPrimaryContainer
                            opacity: 0.55
                        }
                    }

                    Item { Layout.fillWidth: true }

                    MaterialShapeIcon {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.topMargin: -10
                        wrappedShape: "Cookie12Sided"
                        color: Theme.colors.primary
                        symbolColor: Theme.colors.onPrimary
                        symbolName: root.weatherIcon
                        iconSize: 26
                        filled: true
                        padding: 11
                        implicitWidth: 52
                        implicitHeight: 52
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 3
                    rowSpacing: 8
                    columnSpacing: 8

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        icon: "humidity_mid"
                        label: qsTr("Humidity")
                        value: root.humidityLabel
                        iconSize: 20
                        valueSize: 15
                        contentMargins: 10
                        contentSpacing: 8
                    }

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        icon: "air"
                        label: qsTr("Wind")
                        value: root.windLabel
                        iconSize: 20
                        valueSize: 15
                        contentMargins: 10
                        contentSpacing: 8
                    }

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        icon: "rainy"
                        label: qsTr("Rain Chance")
                        value: root.rainLabel
                        iconSize: 20
                        valueSize: 15
                        contentMargins: 10
                        contentSpacing: 8
                    }

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        icon: "visibility"
                        label: qsTr("Visibility")
                        value: root.visibilityLabel
                        iconSize: 20
                        valueSize: 15
                        contentMargins: 10
                        contentSpacing: 8
                    }

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        icon: "wb_twilight"
                        label: qsTr("Sunrise")
                        value: root.sunriseLabel
                        iconSize: 20
                        valueSize: 15
                        contentMargins: 10
                        contentSpacing: 8
                    }

                    WeatherMetric {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        icon: "nights_stay"
                        label: qsTr("Sunset")
                        value: root.sunsetLabel
                        iconSize: 20
                        valueSize: 15
                        contentMargins: 10
                        contentSpacing: 8
                    }
                }
            }
        }
    }
}
