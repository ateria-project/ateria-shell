pragma Singleton

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import Ateria.Files
import qs.src.services.weather
import "CalendarHolidayParser.js" as Parser

QtObject {
    id: root

    readonly property string cacheDirectory: Quickshell.cachePath("calendar-holidays")
    readonly property bool enabled: CalendarSettings.showHolidays
    readonly property string configuredCountryCode: CalendarSettings.countryCode
    readonly property string localeCountryCode: Parser.countryFromLocale(Qt.locale().name)
    readonly property string effectiveCountryCode: {
        if (root.configuredCountryCode.length > 0)
            return root.configuredCountryCode;
        const weatherCountry = String(WeatherService.resolvedCountryCode ?? "").trim().toUpperCase();
        return weatherCountry.length === 2 ? weatherCountry : root.localeCountryCode;
    }
    readonly property bool includeBankHolidays: CalendarSettings.includeBankHolidays
    readonly property int cacheTtlMs: 7 * 24 * 60 * 60 * 1000

    property string loadedCountryCode: ""
    property int loadedYear: 0
    property var holidays: []
    property var holidaysByDate: ({})
    property bool loading: false
    property string lastError: ""
    property int revision: 0

    property var _payloadCache: ({})
    property var _loadedPayload: null
    property double _loadedFetchedAt: 0
    property string _requestedCountryCode: ""
    property int _requestedYear: 0
    property int _requestToken: 0
    property var _activeRequest: null
    property string _expectedCachePath: ""
    property bool _readingCache: false

    function cacheKey(countryCode, year): string {
        return String(countryCode).toUpperCase() + "-" + String(year);
    }

    function cachePath(countryCode, year): string {
        return root.cacheDirectory + "/" + root.cacheKey(countryCode, year) + ".json";
    }

    function clearData(message): void {
        root.loadedCountryCode = "";
        root.loadedYear = 0;
        root.holidays = [];
        root.holidaysByDate = ({});
        root.loading = false;
        root.lastError = String(message ?? "");
        root._loadedPayload = null;
        root._loadedFetchedAt = 0;
        root.revision += 1;
    }

    function cancelRequest(): void {
        root.requestWatchdog.stop();
        const request = root._activeRequest;
        root._activeRequest = null;
        if (request) {
            try {
                request.abort();
            } catch (error) {
                // The request already completed.
            }
        }
    }

    function ensureYear(year): void {
        const requestedYear = Number(year);
        if (!root.enabled) {
            root.clearData("");
            return;
        }
        if (!Number.isFinite(requestedYear) || requestedYear < 1900) {
            root.clearData("");
            return;
        }

        const country = root.effectiveCountryCode;
        if (country.length !== 2) {
            root.clearData(qsTr("Set a holiday country"));
            return;
        }

        const normalizedCountry = country.toUpperCase();
        if (root.loadedCountryCode === normalizedCountry && root.loadedYear === requestedYear)
            return;
        if (root.loading
                && root._requestedCountryCode === normalizedCountry
                && root._requestedYear === requestedYear)
            return;

        root.cancelRequest();
        const token = ++root._requestToken;
        root._requestedCountryCode = normalizedCountry;
        root._requestedYear = requestedYear;
        root.loading = true;
        root.lastError = "";
        root.loadedCountryCode = normalizedCountry;
        root.loadedYear = requestedYear;
        root.holidays = [];
        root.holidaysByDate = ({});
        root.revision += 1;

        const key = root.cacheKey(normalizedCountry, requestedYear);
        const memoryEntry = root._payloadCache[key];
        if (memoryEntry && Array.isArray(memoryEntry.payload)) {
            root.applyPayload(normalizedCountry,
                              requestedYear,
                              memoryEntry.payload,
                              memoryEntry.fetchedAt,
                              token);
            if (Date.now() - memoryEntry.fetchedAt < root.cacheTtlMs)
                return;
            root.fetch(normalizedCountry, requestedYear, token);
            return;
        }

        root._expectedCachePath = root.cachePath(normalizedCountry, requestedYear);
        root._readingCache = true;
        cacheReader.path = root._expectedCachePath;
    }

    function retry(): void {
        if (root.loadedYear > 0)
            root.ensureYear(root.loadedYear);
        else
            root.ensureYear(new Date().getFullYear());
    }

    function applyPayload(countryCode, year, payload, fetchedAt, token): void {
        if (token !== root._requestToken)
            return;

        const list = Parser.normalize(payload, countryCode, year, root.includeBankHolidays);
        root._loadedPayload = payload;
        root._loadedFetchedAt = Number(fetchedAt) || Date.now();
        root.holidays = list;
        root.holidaysByDate = Parser.groupByDate(list);
        root.loading = false;
        root.lastError = "";
        root.revision += 1;
    }

    function fetch(countryCode, year, token): void {
        if (token !== root._requestToken)
            return;

        const currentYear = new Date().getFullYear();
        // Nager v4 is limited to the current year and the next five years.
        // Use v3 for older years while it remains available.
        const useLegacy = year < currentYear || year > currentYear + 5;
        const url = useLegacy
            ? "https://date.nager.at/api/v3/PublicHolidays/"
                + String(year) + "/" + encodeURIComponent(countryCode)
            : "https://nagerholidays.com/api/v4/Holidays/"
                + encodeURIComponent(countryCode) + "/" + String(year);
        const xhr = new XMLHttpRequest();
        let settled = false;

        function finishFailure(message) {
            if (settled || token !== root._requestToken)
                return;
            settled = true;
            root._activeRequest = null;
            root.requestWatchdog.stop();
            root.loading = false;
            root.lastError = String(message ?? "");
        }

        function finishSuccess(payload) {
            if (settled || token !== root._requestToken)
                return;
            settled = true;
            root._activeRequest = null;
            root.requestWatchdog.stop();
            if (!Array.isArray(payload)) {
                finishFailure(qsTr("Invalid holiday response"));
                return;
            }

            const fetchedAt = Date.now();
            const key = root.cacheKey(countryCode, year);
            root._payloadCache[key] = { "payload": payload, "fetchedAt": fetchedAt };
            root.applyPayload(countryCode, year, payload, fetchedAt, token);
            root.writeCache(countryCode, year, payload, fetchedAt);
        }

        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (xhr.status < 200 || xhr.status >= 300) {
                finishFailure(qsTr("Holiday request failed (%1)").arg(xhr.status));
                return;
            }

            try {
                finishSuccess(JSON.parse(xhr.responseText));
            } catch (error) {
                finishFailure(qsTr("Invalid holiday response"));
            }
        };
        xhr.onerror = function() { finishFailure(qsTr("Holiday network error")); };
        xhr.ontimeout = function() { finishFailure(qsTr("Holiday request timed out")); };
        xhr.timeout = 20000;

        root._activeRequest = xhr;
        root.loading = true;
        root.requestWatchdog.restart();
        xhr.open("GET", url);
        xhr.send();
    }

    function writeCache(countryCode, year, payload, fetchedAt): void {
        if (!Files.mkpath(root.cacheDirectory)) {
            root.lastError = Files.lastError || qsTr("Could not create the holiday cache");
            return;
        }

        cacheWriter.path = root.cachePath(countryCode, year);
        cacheWriter.setText(JSON.stringify({
            "version": 1,
            "countryCode": countryCode,
            "year": year,
            "fetchedAt": fetchedAt,
            "payload": payload
        }, null, 2) + "\n");
    }

    function handleCacheLoaded(text): void {
        if (!root._readingCache || cacheReader.path !== root._expectedCachePath)
            return;
        root._readingCache = false;

        let stored = null;
        try {
            stored = JSON.parse(String(text ?? ""));
        } catch (error) {
            stored = null;
        }

        const country = root._requestedCountryCode;
        const year = root._requestedYear;
        if (!stored || stored.version !== 1
                || String(stored.countryCode ?? "").toUpperCase() !== country
                || Number(stored.year) !== year
                || !Array.isArray(stored.payload)) {
            root.fetch(country, year, root._requestToken);
            return;
        }

        const key = root.cacheKey(country, year);
        const cacheKeys = Object.keys(root._payloadCache);
        if (cacheKeys.length >= 6 && !Object.prototype.hasOwnProperty.call(root._payloadCache, key))
            delete root._payloadCache[cacheKeys[0]];
        root._payloadCache[key] = {
            "payload": stored.payload,
            "fetchedAt": Number(stored.fetchedAt) || 0
        };
        root.applyPayload(country, year, stored.payload,
                          Number(stored.fetchedAt) || 0,
                          root._requestToken);
        if (Date.now() - Number(stored.fetchedAt) < root.cacheTtlMs)
            return;
        root.fetch(country, year, root._requestToken);
    }

    function handleCacheFailure(error): void {
        if (!root._readingCache || cacheReader.path !== root._expectedCachePath)
            return;
        root._readingCache = false;
        if (error !== FileViewError.FileNotFound)
            console.warn("CalendarHolidayService: could not read holiday cache:",
                         FileViewError.toString(error));
        root.fetch(root._requestedCountryCode, root._requestedYear, root._requestToken);
    }

    function holidaysForMonth(year, month): var {
        root.revision;
        return Parser.forMonth(root.holidays, year, month);
    }

    onEffectiveCountryCodeChanged: {
        if (!root.enabled)
            return;
        const previousYear = root.loadedYear;
        root.clearData("");
        if (previousYear > 0)
            root.ensureYear(previousYear);
    }

    onIncludeBankHolidaysChanged: {
        if (!root._loadedPayload || root.loadedYear <= 0)
            return;
        root.applyPayload(root.loadedCountryCode,
                          root.loadedYear,
                          root._loadedPayload,
                          root._loadedFetchedAt,
                          root._requestToken);
    }

    onEnabledChanged: {
        if (!root.enabled)
            root.clearData("");
    }

    property FileView cacheReader: FileView {
        path: ""
        watchChanges: false
        preload: true
        printErrors: false

        onLoaded: root.handleCacheLoaded(cacheReader.text())
        onLoadFailed: error => root.handleCacheFailure(error)
    }

    property FileView cacheWriter: FileView {
        path: ""
        atomicWrites: true
        preload: false
        watchChanges: false
        printErrors: false

        onSaveFailed: error => console.warn("CalendarHolidayService: could not save holiday cache:",
                                             FileViewError.toString(error))
    }

    property Timer requestWatchdog: Timer {
        interval: 20000
        repeat: false
        onTriggered: {
            const token = root._requestToken;
            root.cancelRequest();
            if (token === root._requestToken) {
                root.loading = false;
                root.lastError = qsTr("Holiday request timed out");
            }
        }
    }
}
