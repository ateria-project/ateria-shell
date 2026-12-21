pragma Singleton

import QtQuick
import QtCore
import Quickshell.Io
import Ateria.Files
import "TodoData.js" as TodoData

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
        writer.setText(TodoData.serialize(root.list));
    }

    function setList(next): void {
        root.list = next;
        root.save();
    }

    function loadText(text): void {
        root.loaded = true;
        root.lastError = "";
        const result = TodoData.parse(text);
        root.list = result.items;
        if (result.corrupt) {
            // Preserve the unreadable file on disk instead of wiping it.
            root.lastError = qsTr("Todo file was corrupt; leaving it untouched until saved");
        }
    }

    function addTask(description): bool {
        const text = String(description ?? "").trim();
        if (text.length === 0 || !root.loaded)
            return false;
        root.setList(root.list.concat([{ "content": text, "done": false }]));
        return true;
    }

    function setDone(index, done): bool {
        if (index < 0 || index >= root.list.length)
            return false;
        const next = root.list.slice();
        next[index] = Object.assign({}, next[index], { "done": Boolean(done) });
        root.setList(next);
        return true;
    }

    function markDone(index): bool {
        return root.setDone(index, true);
    }

    function markUnfinished(index): bool {
        return root.setDone(index, false);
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
        atomicWrites: true
        preload: false
        watchChanges: false
        printErrors: false

        onSaveFailed: error => {
            root.lastError = qsTr("Could not save the todo list: ") + FileViewError.toString(error);
            console.warn("TodoService:", root.lastError);
        }
    }
}
