pragma Singleton

import QtQuick
import qs.src.core.settings

QtObject {
    id: root

    readonly property bool showHolidays: SettingsStore.value("calendar", "showHolidays") !== false
    readonly property string countryCode: String(SettingsStore.value("calendar", "countryCode") ?? "").trim().toUpperCase()
    readonly property bool includeBankHolidays: SettingsStore.value("calendar", "includeBankHolidays") === true
}
