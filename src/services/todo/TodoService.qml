pragma Singleton

import QtQuick
import QtCore
import Quickshell.Io
import Ateria.Files

// Persistent to-do list for the todo widget. Same storage contract as notes:
// plain JSON in the shared ateria data folder.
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
    readonly property string todoFile: root.dataDirectory + "/todo.json"

    property var list: []
    property bool loaded: false
    property string lastError: ""

    function save(): void {
        if (!Files.mkpath(root.dataDirectory)) {
            root.lastError = Files.lastError || qsTr("Could not create the todo folder");
            return;
        }
        writer.path = root.todoFile;
        writer.setText(JSON.stringify({ "version": 1, "tasks": root.list }, null, 2) + "\n");
    }

    function setList(next): void {
        root.list = next;
        root.save();
    }

    function loadText(text): void {
        root.loaded = true;
        root.lastError = "";
        if (String(text ?? "").trim().length === 0) {
            root.list = [];
            return;
        }
        try {
            const parsed = JSON.parse(text);
            const items = Array.isArray(parsed) ? parsed : (parsed?.tasks ?? []);
            root.list = Array.isArray(items)
                ? items.filter(item => item && typeof item === "object")
                    .map(item => ({ "content": String(item.content ?? ""), "done": item.done === true }))
                    .filter(item => item.content.length > 0)
                : [];
        } catch (error) {
            root.lastError = qsTr("Todo file was corrupt; starting empty");
            root.list = [];
            root.save();
        }
    }

    function addTask(description): bool {
        const text = String(description ?? "").trim();
        if (text.length === 0 || !root.loaded)
            return false;
        root.setList(root.list.concat([{ "content": text, "done": false }]));
        return true;
    }

    function markDone(index): bool {
        if (index < 0 || index >= root.list.length)
            return false;
        const next = root.list.slice();
        next[index] = Object.assign({}, next[index], { "done": true });
        root.setList(next);
        return true;
    }

    function markUnfinished(index): bool {
        if (index < 0 || index >= root.list.length)
            return false;
        const next = root.list.slice();
        next[index] = Object.assign({}, next[index], { "done": false });
        root.setList(next);
        return true;
    }

    function toggleItem(index): bool {
        const item = root.list[index];
        if (!item)
            return false;
        return item.done ? root.markUnfinished(index) : root.markDone(index);
    }

    function deleteItem(index): bool {
        if (index < 0 || index >= root.list.length)
            return false;
        const next = root.list.slice();
        next.splice(index, 1);
        root.setList(next);
        return true;
    }

    Component.onCompleted: reader.path = root.todoFile

    property FileView reader: FileView {
        path: ""
        watchChanges: false
        printErrors: false

        onLoaded: root.loadText(reader.text())
        onLoadFailed: error => {
            root.loaded = true;
            if (error === FileViewError.FileNotFound) {
                root.list = [];
                root.save();
            } else {
                root.lastError = qsTr("Could not read the todo list: ") + FileViewError.toString(error);
            }
        }
    }

    property FileView writer: FileView {
        path: ""
    }
}
