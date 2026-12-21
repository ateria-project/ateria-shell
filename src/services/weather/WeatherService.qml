pragma Singleton

import QtQuick
import Quickshell
import qs.src.services.network
import qs.src.core.settings
import qs.src.services.theme
import "FrogImages.js" as FrogImages

QtObject {
    id: root

    readonly property bool enabled: WeatherSettings.enabled
    readonly property bool available: root.enabled && root.hasData
    readonly property string unitLabel: WeatherSettings.units === WeatherSettings.imperial ? "F" : "C"
    readonly property bool imperialUnits: WeatherSettings.units === WeatherSettings.imperial
    readonly property string humidityText: root.hasData ? Math.round(root.humidity) + "%" : ""
    readonly property string windText: root.hasData
        ? Math.round(root.windSpeed) + (root.imperialUnits ? " mph" : " km/h") : ""
    readonly property string visibilityText: root.hasData
        ? (root.imperialUnits
            ? (root.visibilityMeters / 1609.344).toFixed(1) + " mi"
            : (root.visibilityMeters / 1000).toFixed(1) + " km")
        : ""
    readonly property string temperatureText: root.hasData ? Math.round(root.temperature) + "°" : ""
    readonly property string conditionText: root.conditionFor(root.weatherCode)
    readonly property string feelsLikeText: root.hasData ? Math.round(root.apparentTemperature) + "°" : ""
    readonly property int sceneVariant: Math.floor(root.timeClock.date.getTime() / 3600000)
    readonly property bool nightNow: {
        root.timeClock.date;
        if (!root.hasData)
            return false;
        if (root.sunriseTime && root.sunsetTime
                && Number.isFinite(root.sunriseTime.getTime())
                && Number.isFinite(root.sunsetTime.getTime())) {
            const now = root.timeClock.date;
            return now < root.sunriseTime || now >= root.sunsetTime;
        }
        return !root.isDay;
    }
    readonly property var frog: root.hasData ? FrogImages.infoFor(root.weatherCode, !root.nightNow, root.sceneVariant) : null
    readonly property string frogImage: root.frog ? Qt.resolvedUrl("../../../assets/weather/frogs/" + root.frog.file) : ""
    readonly property string frogIconSource: root.frog ? Qt.resolvedUrl("../../../assets/weather/icons/" + (ThemeService.darkMode ? "dark/" : "light/") + root.frog.icon) : ""
    readonly property color frogSkyColor: root.frog ? root.frog.sky : "#b9c6d2"

    readonly property var selectedDayData: root.dailyForecast.length > root.selectedDay ? root.dailyForecast[root.selectedDay] : null
    readonly property bool showingToday: root.selectedDay === 0 || !root.selectedDayData
    readonly property string displayDayLabel: root.showingToday ? qsTr("Now") : (root.selectedDayData ? root.selectedDayData.label : qsTr("Now"))
    readonly property int displayCode: root.showingToday ? root.weatherCode : root.selectedDayData.code
    readonly property bool displayIsDay: root.showingToday ? !root.nightNow : true
    readonly property string displayTemperatureText: root.showingToday ? root.temperatureText : (root.selectedDayData ? Math.round(root.selectedDayData.high) + "°" : "")
    readonly property real displayHigh: root.showingToday ? root.high : (root.selectedDayData ? root.selectedDayData.high : 0)
    readonly property real displayLow: root.showingToday ? root.low : (root.selectedDayData ? root.selectedDayData.low : 0)
    readonly property string displayConditionText: root.conditionFor(root.displayCode)
    readonly property string displayFeelsLikeText: root.showingToday ? root.feelsLikeText : ""
    readonly property var displayHourly: root.showingToday ? root.hourly : (root.selectedDayData && root.selectedDayData.hours ? root.selectedDayData.hours.slice(7, 19) : [])
    readonly property var displayFrog: root.hasData ? FrogImages.infoFor(root.displayCode, root.displayIsDay, root.sceneVariant) : null
    readonly property string displayFrogImage: root.displayFrog ? Qt.resolvedUrl("../../../assets/weather/frogs/" + root.displayFrog.file) : ""
    readonly property string displayIconSource: root.displayFrog ? Qt.resolvedUrl("../../../assets/weather/icons/" + (ThemeService.darkMode ? "dark/" : "light/") + root.displayFrog.icon) : ""
    readonly property color displayFrogSkyColor: root.displayFrog ? root.displayFrog.sky : "#b9c6d2"
    readonly property int forecastDays: Math.max(1, Math.min(10, WeatherSettings.forecastDays))
    readonly property var visibleForecast: root.dailyForecast.length > 0 ? root.dailyForecast.slice(0, root.forecastDays) : []

    readonly property string accessibleText: root.hasData
        ? qsTr("%1, %2").arg(root.temperatureText + root.unitLabel).arg(root.conditionText)
        : ""

    property bool hasData: false
    property bool loading: false
    property bool hasCoordinates: false
    property string lastError: ""
    property real temperature: 0
    property real apparentTemperature: 0
    property int humidity: 0
    property real windSpeed: 0
    property real visibilityMeters: 0
    property real high: 0
    property real low: 0
    property int weatherCode: -1
    property bool isDay: true
    property int selectedDay: 0
    property var hourly: []
    property var dailyForecast: []
    property var sunriseTime: null
    property var sunsetTime: null
    property string resolvedLocation: ""
    property string resolvedLocationName: ""
    property string resolvedCountryCode: ""
    property real latitude: 0
    property real longitude: 0
    property string resolvedFor: ""
    property int requestToken: 0
    property var activeRequest: null
    property var activeRequestFailure: null
    property int retryDelayMinutes: 2
    property real autoResolvedAt: 0

    function initialize(): bool {
        if (SettingsStore.ready)
            root.scheduleRefresh();
        return root.enabled;
    }

    function conditionFor(code): string {
        if (code === 0)
            return qsTr("Clear sky");
        if (code === 1)
            return qsTr("Mainly clear");
        if (code === 2)
            return qsTr("Partly cloudy");
        if (code === 3)
            return qsTr("Overcast");
        if (code === 45 || code === 48)
            return qsTr("Fog");
        if (code >= 51 && code <= 57)
            return qsTr("Drizzle");
        if (code >= 61 && code <= 67)
            return qsTr("Rain");
        if (code >= 71 && code <= 77)
            return qsTr("Snow");
        if (code >= 80 && code <= 82)
            return qsTr("Rain showers");
        if (code === 85 || code === 86)
            return qsTr("Snow showers");
        if (code >= 95)
            return qsTr("Thunderstorm");

        return qsTr("Unknown");
    }

    function selectDay(index): void {
        if (index >= 0 && index < root.visibleForecast.length)
            root.selectedDay = index;
    }

    function isPrecipitationCode(code): bool {
        return (code >= 51 && code <= 67)
            || (code >= 71 && code <= 77)
            || (code >= 80 && code <= 86)
            || (code >= 95 && code <= 99);
    }

    function iconSourceFor(code, isDay): string {
        return Qt.resolvedUrl("../../../assets/weather/icons/" + (ThemeService.darkMode ? "dark/" : "light/") + FrogImages.iconFor(code, isDay));
    }

    function locationLabel(parts): string {
        const labels = [];
        for (const part of parts) {
            const label = String(part ?? "").trim();
            if (label.length > 0 && labels.indexOf(label) === -1)
                labels.push(label);
        }
        return labels.join(", ");
    }

    function shortLocationLabel(parts): string {
        for (const part of parts) {
            const label = String(part ?? "").trim();
            if (label.length > 0)
                return label;
        }
        return "";
    }

    function cancelRequest() {
        const request = root.activeRequest;
        root.activeRequest = null;
        root.activeRequestFailure = null;
        root.requestWatchdog.stop();
        if (request) {
            try {
                request.abort();
            } catch (error) {
                // The request already finished.
            }
        }
    }

    // Qt's XMLHttpRequest timeout should fire, but a stuck name lookup or a
    // network that disappeared mid-request can leave it pending indefinitely.
    // Without this watchdog the shell would never reach finishFailure() and
    // therefore never schedule a retry.
    function handleRequestWatchdog() {
        const failure = root.activeRequestFailure;
        const request = root.activeRequest;
        if (failure === null) {
            if (root.loading)
                root.finishFailure(qsTr("Weather request timed out"));
            return;
        }

        // Let completeFailure clear the active request and stop the watchdog.
        failure(qsTr("Weather request timed out"));
        if (request) {
            try {
                request.abort();
            } catch (error) {
                // The request already finished.
            }
        }
    }

    function requestJson(url, onSuccess, onFailure) {
        const xhr = new XMLHttpRequest();
        let settled = false;

        function completeFailure(message) {
            if (settled)
                return;
            settled = true;
            // A cancelled or superseded request must not start fallback work
            // for a refresh that is no longer current.
            if (root.activeRequest !== xhr)
                return;
            root.activeRequest = null;
            root.activeRequestFailure = null;
            root.requestWatchdog.stop();
            onFailure(message);
        }

        function completeSuccess(data) {
            if (settled)
                return;
            settled = true;
            if (root.activeRequest !== xhr)
                return;
            root.activeRequest = null;
            root.activeRequestFailure = null;
            root.requestWatchdog.stop();
            onSuccess(data);
        }

        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;

            if (xhr.status < 200 || xhr.status >= 300) {
                completeFailure(qsTr("Weather request failed (%1)").arg(xhr.status));
                return;
            }

            try {
                completeSuccess(JSON.parse(xhr.responseText));
            } catch (error) {
                completeFailure(qsTr("Invalid weather response"));
            }
        };
        xhr.onerror = function() {
            completeFailure(qsTr("Weather network error"));
        };
        xhr.ontimeout = function() {
            completeFailure(qsTr("Weather request timed out"));
        };
        xhr.timeout = 20000;
        xhr.open("GET", url);
        root.activeRequest = xhr;
        root.activeRequestFailure = completeFailure;
        root.requestWatchdog.restart();
        xhr.send();
    }

    function scheduleRefresh() {
        if (!root.enabled)
            return;

        root.refreshDebounce.restart();
    }

    // NetworkManager becomes reachable some time after the shell starts, and
    // connections can come back long after an initial request failed. Do not
    // wait for the normal backoff/refresh interval in that case: reset the
    // backoff and retry as soon as connectivity is restored.
    function networkRecovered() {
        if (!root.enabled)
            return;

        root.retryDelayMinutes = 2;
        root.scheduleRefresh();
    }

    function refresh() {
        if (!root.enabled)
            return;

        root.refreshDebounce.stop();
        root.retryTimer.stop();
        const token = ++root.requestToken;
        root.cancelRequest();
        root.loading = true;
        root.resolveLocation(function(ok, message) {
            if (token !== root.requestToken)
                return;
            if (!ok) {
                root.finishFailure(message);
                return;
            }

            root.fetchForecast(token);
        });
    }

    function resolveLocation(callback) {
        const requested = WeatherSettings.location;
        const now = Date.now();

        if (root.hasCoordinates) {
            if (requested.length > 0 && root.resolvedFor === requested) {
                callback(true, "");
                return;
            }
            // IP locations rarely change. Re-resolve a few times per day so
            // moving to another network is picked up without polling.
            if (requested.length === 0 && root.autoResolvedAt > 0 && now - root.autoResolvedAt < 6 * 60 * 60 * 1000) {
                callback(true, "");
                return;
            }
        }

        function applyAutoLocation(data) {
            if (!data || data.success === false)
                return false;
            const latitude = Number(data.latitude);
            const longitude = Number(data.longitude);
            if (!Number.isFinite(latitude) || !Number.isFinite(longitude)
                    || latitude < -90 || latitude > 90
                    || longitude < -180 || longitude > 180)
                return false;

            root.latitude = latitude;
            root.longitude = longitude;
            root.resolvedLocation = root.locationLabel([data.city, data.region, data.country_code]);
            root.resolvedLocationName = root.shortLocationLabel([data.city, data.region, data.country_code]);
            root.resolvedCountryCode = String(data.country_code ?? "").trim().toUpperCase();
            root.resolvedFor = "";
            root.autoResolvedAt = Date.now();
            root.hasCoordinates = true;
            return true;
        }

        if (requested.length === 0) {
            function tryFallbackAuto(message) {
                root.requestJson("https://ipapi.co/json/", function(data) {
                    if (applyAutoLocation(data))
                        callback(true, "");
                    else
                        callback(false, qsTr("Could not detect location"));
                }, function(fallbackMessage) {
                    callback(false, message || fallbackMessage);
                });
            }

            root.requestJson("https://ipwho.is/?fields=success,latitude,longitude,city,region,country_code", function(data) {
                if (applyAutoLocation(data))
                    callback(true, "");
                else
                    tryFallbackAuto(qsTr("Could not detect location"));
            }, tryFallbackAuto);
            return;
        }

        const url = "https://geocoding-api.open-meteo.com/v1/search?name="
            + encodeURIComponent(requested)
            + "&count=1&language=en&format=json";
        root.requestJson(url, function(data) {
            const result = data && data.results ? data.results[0] : null;
            if (!result) {
                root.geocodeFallback(requested, callback);
                return;
            }

            const latitude = Number(result.latitude);
            const longitude = Number(result.longitude);
            if (!Number.isFinite(latitude) || !Number.isFinite(longitude)
                    || latitude < -90 || latitude > 90
                    || longitude < -180 || longitude > 180) {
                callback(false, qsTr("Location not found"));
                return;
            }

            root.latitude = latitude;
            root.longitude = longitude;
            root.resolvedLocation = root.locationLabel([result.name, result.admin1, result.country_code]);
            root.resolvedLocationName = root.shortLocationLabel([result.name, result.admin1, result.country_code]);
            root.resolvedCountryCode = String(result.country_code ?? "").trim().toUpperCase();
            root.resolvedFor = requested;
            root.autoResolvedAt = 0;
            root.hasCoordinates = true;
            callback(true, "");
        }, function(message) {
            callback(false, message);
        });
    }

    // Open-Meteo's gazetteer has no entry for many villages and districts.
    // Retry the name with Photon (OpenStreetMap) before giving up.
    function geocodeFallback(requested, callback) {
        const url = "https://photon.komoot.io/api/?q="
            + encodeURIComponent(requested)
            + "&limit=1";
        root.requestJson(url, function(data) {
            const feature = data && Array.isArray(data.features) ? data.features[0] : null;
            const coordinates = feature && feature.geometry ? feature.geometry.coordinates : null;
            const longitude = coordinates ? Number(coordinates[0]) : NaN;
            const latitude = coordinates ? Number(coordinates[1]) : NaN;
            const properties = feature && feature.properties ? feature.properties : {};
            // Photon matches fuzzily, so ignore a result whose name does not
            // resemble the query instead of showing weather for a random place.
            const normalizedQuery = requested.trim().toLowerCase();
            const normalizedName = String(properties.name ?? "").trim().toLowerCase();
            const nameMatches = normalizedName.length > 0
                && (normalizedQuery === normalizedName
                    || normalizedQuery.startsWith(normalizedName)
                    || normalizedName.startsWith(normalizedQuery));
            if (!nameMatches || !Number.isFinite(latitude) || !Number.isFinite(longitude)
                    || latitude < -90 || latitude > 90
                    || longitude < -180 || longitude > 180) {
                callback(false, qsTr("Location not found"));
                return;
            }

            root.latitude = latitude;
            root.longitude = longitude;
            root.resolvedLocation = root.locationLabel([properties.name, properties.county ?? properties.city ?? properties.state, properties.countrycode]);
            root.resolvedLocationName = root.shortLocationLabel([properties.name, properties.county ?? properties.city ?? properties.state, properties.countrycode]);
            root.resolvedCountryCode = String(properties.countrycode ?? "").trim().toUpperCase();
            root.resolvedFor = requested;
            root.autoResolvedAt = 0;
            root.hasCoordinates = true;
            callback(true, "");
        }, function(message) {
            callback(false, message);
        });
    }

    function fetchForecast(token) {
        const unit = WeatherSettings.units === WeatherSettings.imperial ? "fahrenheit" : "celsius";
        const url = "https://api.open-meteo.com/v1/forecast?latitude="
            + root.latitude
            + "&longitude="
            + root.longitude
            + "&current=temperature_2m,apparent_temperature,weather_code,is_day,relative_humidity_2m,wind_speed_10m,visibility"
            + "&hourly=temperature_2m,weather_code,precipitation_probability,is_day"
            + "&daily=weather_code,sunrise,sunset,temperature_2m_max,temperature_2m_min"
            + "&timezone=auto&forecast_days=10"
            + "&temperature_unit="
            + unit
            + "&wind_speed_unit="
            + (WeatherSettings.units === WeatherSettings.imperial ? "mph" : "kmh");

        root.requestJson(url, function(data) {
            if (token !== root.requestToken)
                return;

            const current = data ? data.current : null;
            const daily = data ? data.daily : null;
            if (!current || !daily || !Array.isArray(daily.temperature_2m_max) || !Array.isArray(daily.temperature_2m_min) || daily.temperature_2m_max.length === 0) {
                root.finishFailure(qsTr("Incomplete weather response"));
                return;
            }

            const currentTemperature = Number(current.temperature_2m);
            const currentApparent = Number(current.apparent_temperature);
            const currentHigh = Number(daily.temperature_2m_max[0]);
            const currentLow = Number(daily.temperature_2m_min[0]);
            if (!Number.isFinite(currentTemperature) || !Number.isFinite(currentApparent)
                    || !Number.isFinite(currentHigh) || !Number.isFinite(currentLow)) {
                root.finishFailure(qsTr("Incomplete weather response"));
                return;
            }

            root.temperature = currentTemperature;
            root.apparentTemperature = currentApparent;
            root.humidity = Math.round(Number(current.relative_humidity_2m) || 0);
            root.windSpeed = Number(current.wind_speed_10m) || 0;
            root.visibilityMeters = Number(current.visibility) || 0;
            root.weatherCode = Number(current.weather_code);
            root.isDay = Number(current.is_day) === 1;
            root.high = currentHigh;
            root.low = currentLow;
            root.sunriseTime = daily.sunrise && daily.sunrise[0] ? new Date(String(daily.sunrise[0])) : null;
            root.sunsetTime = daily.sunset && daily.sunset[0] ? new Date(String(daily.sunset[0])) : null;

            const hourly = data.hourly;
            const hourlyByDate = {};
            const entries = [];
            if (hourly && Array.isArray(hourly.time)) {
                for (let index = 0; index < hourly.time.length; ++index) {
                    const rawTime = String(hourly.time[index]);
                    const key = rawTime.slice(0, 10);
                    const date = new Date(rawTime);
                    const temperature = Number(hourly.temperature_2m[index]);
                    if (!Number.isFinite(date.getTime()) || !Number.isFinite(temperature))
                        continue;
                    if (!hourlyByDate[key])
                        hourlyByDate[key] = [];
                    hourlyByDate[key].push({
                        time: date,
                        label: Qt.formatDateTime(date, "h AP"),
                        temperature: temperature,
                        code: Number(hourly.weather_code[index]),
                        isDay: Number(hourly.is_day[index]) === 1,
                        precipitation: Number(hourly.precipitation_probability[index] ?? 0)
                    });
                }

                const hourStart = new Date();
                hourStart.setMinutes(0, 0, 0);
                let startIndex = hourly.time.findIndex(value => new Date(value) >= hourStart);
                if (startIndex < 0)
                    startIndex = 0;
                for (let index = startIndex; index < hourly.time.length && entries.length < 12; ++index) {
                    const date = new Date(hourly.time[index]);
                    const temperature = Number(hourly.temperature_2m[index]);
                    if (!Number.isFinite(date.getTime()) || !Number.isFinite(temperature))
                        continue;
                    entries.push({
                        time: date,
                        label: entries.length === 0 ? qsTr("Now") : Qt.formatDateTime(date, "h AP"),
                        temperature: temperature,
                        code: Number(hourly.weather_code[index]),
                        isDay: Number(hourly.is_day[index]) === 1,
                        precipitation: Number(hourly.precipitation_probability[index] ?? 0)
                    });
                }
            }
            root.hourly = entries;

            const days = [];
            if (daily && Array.isArray(daily.time)) {
                for (let index = 0; index < daily.time.length && index < 10; ++index) {
                    const date = new Date(String(daily.time[index]) + "T00:00");
                    const code = Number(daily.weather_code[index]);
                    const high = Number(daily.temperature_2m_max[index]);
                    const low = Number(daily.temperature_2m_min[index]);
                    if (!Number.isFinite(date.getTime()) || !Number.isFinite(high) || !Number.isFinite(low))
                        continue;
                    days.push({
                        time: date,
                        label: index === 0 ? qsTr("Today") : Qt.formatDateTime(date, "ddd"),
                        code: Number.isFinite(code) ? code : 0,
                        high: high,
                        low: low,
                        hours: hourlyByDate[String(daily.time[index])] ?? []
                    });
                }
            }
            // Keep a selected future date stable when the forecast window
            // rolls over at midnight instead of silently selecting another day.
            const previousDayTime = root.selectedDay > 0 && root.selectedDayData
                ? root.selectedDayData.time.getTime()
                : null;
            root.dailyForecast = days;
            if (root.selectedDay > 0) {
                const preservedIndex = previousDayTime === null
                    ? -1
                    : days.findIndex(day => day.time.getTime() === previousDayTime);
                root.selectedDay = preservedIndex >= 0 ? preservedIndex : 0;
            } else if (root.selectedDay >= days.length) {
                root.selectedDay = 0;
            }
            root.hasData = true;
            root.loading = false;
            root.lastError = "";
            root.retryDelayMinutes = 2;
            root.retryTimer.stop();
        }, function(message) {
            if (token !== root.requestToken)
                return;
            root.finishFailure(message);
        });
    }

    function finishFailure(message) {
        root.loading = false;
        root.lastError = message;
        if (!root.enabled)
            return;

        // Back off instead of retrying every few seconds while offline. The
        // cap stays short enough that weather also recovers if the shell never
        // sees a NetworkManager connectivity event.
        root.retryTimer.interval = root.retryDelayMinutes * 60000;
        root.retryDelayMinutes = Math.min(Math.max(5, WeatherSettings.refreshMinutes), root.retryDelayMinutes * 2);
        root.retryTimer.restart();
    }

    property SystemClock timeClock: SystemClock {
        precision: SystemClock.Minutes
    }

    // Coalesce bursts of settings changes into one network request.
    property Timer refreshDebounce: Timer {
        interval: 200
        repeat: false
        onTriggered: root.refresh()
    }

    property Timer refreshTimer: Timer {
        interval: Math.max(1, WeatherSettings.refreshMinutes) * 60000
        repeat: true
        running: root.enabled
        onTriggered: root.refresh()
    }

    property Timer retryTimer: Timer {
        interval: 5 * 60000
        repeat: false
        onTriggered: root.refresh()
    }

    property Timer requestWatchdog: Timer {
        // Slightly longer than the XHR timeout so a working timeout still
        // produces its own, more specific error message first.
        interval: 25000
        repeat: false
        onTriggered: root.handleRequestWatchdog()
    }

    property Connections weatherSettingsConnections: Connections {
        target: WeatherSettings

        function onEnabledChanged() {
            if (root.enabled) {
                root.scheduleRefresh();
            } else {
                ++root.requestToken;
                root.cancelRequest();
                root.refreshDebounce.stop();
                root.loading = false;
                root.retryDelayMinutes = 2;
                root.refreshTimer.stop();
                root.retryTimer.stop();
            }
        }

        function onLocationChanged() {
            ++root.requestToken;
            root.cancelRequest();
            root.hasCoordinates = false;
            root.resolvedLocation = "";
            root.resolvedLocationName = "";
            root.resolvedCountryCode = "";
            root.resolvedFor = "";
            root.autoResolvedAt = 0;
            root.refreshDebounce.stop();
            root.scheduleRefresh();
        }

        function onUnitsChanged() {
            ++root.requestToken;
            root.cancelRequest();
            root.scheduleRefresh();
        }

        function onForecastDaysChanged() {
            if (root.selectedDay >= root.visibleForecast.length)
                root.selectedDay = 0;
        }

        function onRefreshMinutesChanged() {
            if (root.enabled)
                root.refreshTimer.restart();
        }
    }

    property Connections networkConnections: Connections {
        target: NetworkService

        // `hasInternet` flips only after NetworkManager's connectivity check
        // confirms a route, while `connected` also covers networks where that
        // check is unavailable. Listen to both and let the refresh debounce
        // coalesce the events.
        function onHasInternetChanged() {
            if (NetworkService.hasInternet)
                root.networkRecovered();
        }

        function onConnectedChanged() {
            if (NetworkService.connected)
                root.networkRecovered();
        }
    }

    property Connections settingsConnections: Connections {
        target: SettingsStore

        function onReadyChanged() {
            if (SettingsStore.ready)
                root.scheduleRefresh();
        }
    }

    Component.onCompleted: {
        if (SettingsStore.ready)
            root.scheduleRefresh();
    }
}
