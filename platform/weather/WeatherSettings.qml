pragma Singleton

import QtQuick
import qs.platform.settings

QtObject {
    id: root

    readonly property string metric: "metric"
    readonly property string imperial: "imperial"

    readonly property var schema: ({
            "enabled": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Show weather"),
                description: qsTr("Displays current conditions to the right of the clock."),
                group: "weather",
                order: 10
            },
            "location": {
                type: "string",
                defaultValue: "",
                placeholder: qsTr("Auto-detect"),
                label: qsTr("Location"),
                description: qsTr("City name used for the forecast. Leave empty to detect the location from your IP address."),
                group: "weather",
                order: 20
            },
            "units": {
                type: "enum",
                defaultValue: root.metric,
                options: [
                    { id: root.metric, label: qsTr("Metric (°C)") },
                    { id: root.imperial, label: qsTr("Imperial (°F)") }
                ],
                label: qsTr("Units"),
                description: qsTr("Temperature unit used in the bar and forecast."),
                group: "weather",
                order: 30
            },
            "forecastDays": {
                type: "int",
                minimum: 1,
                maximum: 10,
                stepSize: 1,
                defaultValue: 8,
                label: qsTr("Forecast days"),
                description: qsTr("Number of daily forecast cards shown in the weather panel."),
                group: "weather",
                order: 35
            },
            "refreshMinutes": {
                type: "int",
                minimum: 5,
                maximum: 240,
                stepSize: 5,
                defaultValue: 30,
                label: qsTr("Refresh interval"),
                description: qsTr("Minutes between forecast updates."),
                group: "weather",
                order: 40
            }
        })

    readonly property bool enabled: SettingsService.value("weather", "enabled") ?? true
    readonly property string location: String(SettingsService.value("weather", "location") ?? "").trim()
    readonly property string units: SettingsService.value("weather", "units") || root.metric
    readonly property int forecastDays: SettingsService.value("weather", "forecastDays") ?? 8
    readonly property int refreshMinutes: SettingsService.value("weather", "refreshMinutes") ?? 30
}
