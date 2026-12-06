pragma Singleton

import QtQuick
import qs.src.core.settings

QtObject {
    id: root

    readonly property string metric: "metric"
    readonly property string imperial: "imperial"

    readonly property bool enabled: SettingsStore.value("weather", "enabled") ?? true
    readonly property string location: String(SettingsStore.value("weather", "location") ?? "").trim()
    readonly property string units: SettingsStore.value("weather", "units") || root.metric
    readonly property int forecastDays: SettingsStore.value("weather", "forecastDays") ?? 8
    readonly property int refreshMinutes: SettingsStore.value("weather", "refreshMinutes") ?? 30
}
