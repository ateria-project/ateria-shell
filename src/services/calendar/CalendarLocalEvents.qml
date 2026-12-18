pragma Singleton

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import Ateria.Files
import "CalendarHolidayParser.js" as Parser

QtObject {
    id: root

    readonly property string dataDirectory: {
        let path = String(StandardPaths.writableLocation(StandardPaths.GenericDataLocation));
        if (path.startsWith("file://"))
            path = decodeURIComponent(path.slice(7));
        else if (path.startsWith("file:"))
            path = decodeURIComponent(path.slice(5));
        return path.replace(/\/+$/, "") + "/ateria";
    }
    readonly property string eventsFile: root.dataDirectory + "/calendar-events.json"
    readonly property int revision: root._revision

    property var events: []
    property var eventsByDate: ({})
    property string lastError: ""
    // Validation errors belong to the event editor. Keeping them separate lets
    // the Events list show persistence/loading failures without echoing a
    // duplicate of the editor's message.
    property bool lastErrorIsValidation: false
    property bool loaded: false
    property int _revision: 0

    function dateKey(value): string {
        if (!value || typeof value.getFullYear !== "function")
            return "";
        return value.getFullYear() + "-"
            + (value.getMonth() < 9 ? "0" : "") + String(value.getMonth() + 1) + "-"
            + (value.getDate() < 10 ? "0" : "") + String(value.getDate());
    }

    function normalizeTime(value): string {
        const text = String(value ?? "").trim();
        return /^([01]\d|2[0-3]):[0-5]\d$/.test(text) ? text : "";
    }

    function normalizeEvent(value): var {
        if (!value || typeof value !== "object")
            return null;
        const date = String(value.date ?? "").trim();
        if (!/^\d{4}-\d{2}-\d{2}$/.test(date))
            return null;
        const title = String(value.title ?? "").trim();
        if (title.length === 0)
            return null;
        const time = root.normalizeTime(value.time);
        if (String(value.time ?? "").trim().length > 0 && time.length === 0)
            return null;

        const year = Number(date.slice(0, 4));
        const month = Number(date.slice(5, 7)) - 1;
        const day = Number(date.slice(8, 10));
        return {
            "id": String(value.id ?? (date + "-" + title)),
            "title": title,
            "date": date,
            "dateKey": date,
            "year": year,
            "month": month,
            "day": day,
            "time": time,
            "allDay": time.length === 0,
            "kind": "local",
            "sourceName": qsTr("Personal")
        };
    }

    function sortEvents(items): var {
        const result = items.slice();
        result.sort((left, right) => {
            if (left.date !== right.date)
                return left.date < right.date ? -1 : 1;
            if (left.allDay !== right.allDay)
                return left.allDay ? -1 : 1;
            if (left.time !== right.time)
                return left.time < right.time ? -1 : 1;
            return left.title.localeCompare(right.title);
        });
        return result;
    }

    function rebuild(items): void {
        const normalized = [];
        for (const item of items ?? []) {
            const event = root.normalizeEvent(item);
            if (event)
                normalized.push(event);
        }
        root.events = root.sortEvents(normalized);
        root.eventsByDate = Parser.groupByDate(root.events);
        root._revision += 1;
    }

    function clearValidationError(): void {
        if (!root.lastErrorIsValidation)
            return;
        root.lastError = "";
        root.lastErrorIsValidation = false;
    }

    function loadText(text): void {
        root.loaded = true;
        root.lastError = "";
        root.lastErrorIsValidation = false;
        if (String(text ?? "").trim().length === 0) {
            root.rebuild([]);
            return;
        }

        try {
            const stored = JSON.parse(text);
            root.rebuild(Array.isArray(stored.events) ? stored.events : []);
        } catch (error) {
            root.lastError = qsTr("Could not parse local events");
            root.lastErrorIsValidation = false;
            root.rebuild([]);
        }
    }

    function save(): void {
        if (!Files.mkpath(root.dataDirectory)) {
            root.lastError = Files.lastError || qsTr("Could not create the calendar data folder");
            root.lastErrorIsValidation = false;
            return;
        }
        writer.path = root.eventsFile;
        writer.setText(JSON.stringify({
            "version": 1,
            "events": root.events
        }, null, 2) + "\n");
    }

    function addEvent(title, date, time): bool {
        if (!root.loaded) {
            root.lastError = qsTr("Calendar events are still loading");
            root.lastErrorIsValidation = false;
            return false;
        }

        const eventTitle = String(title ?? "").trim();
        const key = root.dateKey(date);
        const normalizedTime = String(time ?? "").trim();
        if (eventTitle.length === 0 || key.length === 0) {
            root.lastError = qsTr("Enter an event title and date");
            root.lastErrorIsValidation = true;
            return false;
        }
        if (normalizedTime.length > 0 && root.normalizeTime(normalizedTime).length === 0) {
            root.lastError = qsTr("Use 24-hour time such as 09:30");
            root.lastErrorIsValidation = true;
            return false;
        }

        const event = root.normalizeEvent({
            "id": String(Date.now()) + "-" + String(Math.floor(Math.random() * 100000)),
            "title": eventTitle,
            "date": key,
            "time": normalizedTime
        });
        if (!event)
            return false;

        const next = root.events.slice();
        next.push(event);
        root.rebuild(next);
        root.save();
        root.lastError = "";
        root.lastErrorIsValidation = false;
        return true;
    }

    function removeEvent(id): bool {
        const next = root.events.filter(event => event.id !== String(id));
        if (next.length === root.events.length)
            return false;
        root.rebuild(next);
        root.save();
        root.lastError = "";
        root.lastErrorIsValidation = false;
        return true;
    }

    function eventsForMonth(year, month): var {
        root.revision;
        return root.events.filter(event => {
            return Number(event.year) === Number(year) && Number(event.month) === Number(month);
        });
    }

    Component.onCompleted: reader.path = root.eventsFile

    property FileView reader: FileView {
        path: ""
        watchChanges: false
        printErrors: false

        onLoaded: root.loadText(reader.text())
        onLoadFailed: error => {
            root.loaded = true;
            root.lastErrorIsValidation = false;
            if (error !== FileViewError.FileNotFound) {
                root.lastError = qsTr("Could not read local events: ")
                    + FileViewError.toString(error);
            }
            root.rebuild([]);
        }
    }

    property FileView writer: FileView {
        path: ""
        atomicWrites: true
        preload: false
        watchChanges: false
        printErrors: false

        onSaveFailed: error => {
            root.lastError = qsTr("Could not save local events: ")
                + FileViewError.toString(error);
            root.lastErrorIsValidation = false;
        }
    }
}
