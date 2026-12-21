pragma Singleton

import QtQuick
import QtCore
import Quickshell.Io
import Ateria.Files

// Persistent note list for the notes widget. Stored as JSON next to the
// calendar's local events so everything user-authored lives in one folder.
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
    readonly property string notesFile: root.dataDirectory + "/notes.json"

    property var list: []
    property bool loaded: false
    property string lastError: ""

    function save(): void {
        if (!Files.mkpath(root.dataDirectory)) {
            root.lastError = Files.lastError || qsTr("Could not create the notes folder");
            return;
        }
        writer.path = root.notesFile;
        writer.setText(JSON.stringify({ "version": 1, "notes": root.list }, null, 2) + "\n");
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
            const items = Array.isArray(parsed) ? parsed : (parsed?.notes ?? []);
            root.list = Array.isArray(items) ? items.filter(note => note && typeof note === "object") : [];
        } catch (error) {
            root.lastError = qsTr("Notes file was corrupt; starting empty");
            root.list = [];
            root.save();
        }
    }

    function addNote(content): string {
        const text = String(content ?? "").trim();
        if (text.length === 0 || !root.loaded)
            return "";
        const note = {
            "id": String(Date.now()) + "-" + String(Math.floor(Math.random() * 100000)),
            "content": text,
            "createdAt": Date.now()
        };
        root.setList(root.list.concat([note]));
        return note.id;
    }

    function updateNote(id, content): bool {
        const index = root.list.findIndex(note => String(note.id) === String(id));
        const text = String(content ?? "").trim();
        if (index < 0 || text.length === 0)
            return false;
        const next = root.list.slice();
        next[index] = Object.assign({}, next[index], { "content": text });
        root.setList(next);
        return true;
    }

    function deleteNote(id): bool {
        const next = root.list.filter(note => String(note.id) !== String(id));
        if (next.length === root.list.length)
            return false;
        root.setList(next);
        return true;
    }

    Component.onCompleted: reader.path = root.notesFile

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
                root.lastError = qsTr("Could not read notes: ") + FileViewError.toString(error);
            }
        }
    }

    property FileView writer: FileView {
        path: ""
    }
}
