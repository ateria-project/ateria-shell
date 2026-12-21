pragma Singleton

import QtQuick
import QtCore
import Quickshell.Io
import "../../schemas/index.js" as SettingsSchema
import "SettingsSchema.js" as Schema

// Typed settings store.
//
// The store owns one SettingsKey object per schema key. Bindings call
// value(namespace, key) and therefore depend only on that key's `value`
// property, not on a global revision. Values are persisted atomically and
// changes are coalesced into one write.
QtObject {
    id: root

    readonly property int schemaVersion: 1
    readonly property string configDirectory: {
        let path = String(StandardPaths.writableLocation(StandardPaths.GenericConfigLocation));
        if (path.startsWith("file://"))
            path = decodeURIComponent(path.slice(7));
        else if (path.startsWith("file:"))
            path = decodeURIComponent(path.slice(5));
        return path.replace(/\/+$/, "") + "/ateria";
    }
    readonly property string settingsFile: root.configDirectory + "/settings.json"
    readonly property string backupFile: root.settingsFile + ".bak"

    signal valueChanged(string namespace, string key, var value)

    property bool ready: false
    property bool loading: false
    property bool dirty: false
    property bool saving: false
    property string lastError: ""

    property var _keys: ({})
    property var _schema: ({})
    property var _extra: ({})
    property int _inFlightRevision: 0
    property int _revision: 0
    property int _retryAttempts: 0
    property string _lastSavedText: ""

    function registerAll() {
        if (Object.keys(root._schema).length > 0)
            return;
        root._keys = {};
        root._schema = {};
        for (const namespace of Object.keys(SettingsSchema.namespaces))
            root.registerSchema(namespace, SettingsSchema.namespaces[namespace]);
    }

    function registerSchema(namespace, definitions) {
        if (root._schema[namespace]) {
            console.warn("SettingsStore: duplicate namespace", namespace);
            return false;
        }
        if (!definitions || typeof definitions !== "object") {
            console.warn("SettingsStore: invalid schema for", namespace);
            return false;
        }

        const group = {};
        for (const name of Object.keys(definitions)) {
            const definition = definitions[name];
            const key = keyComponent.createObject(root, {
                namespace: namespace,
                name: name,
                definition: definition,
                value: Schema.defaultValue(definition)
            });
            if (!key) {
                console.error("SettingsStore: could not create key", namespace + "." + name);
                return false;
            }
            group[name] = key;
        }

        root._keys[namespace] = group;
        root._schema[namespace] = definitions;
        return true;
    }

    function namespaces() {
        return Object.keys(root._schema);
    }

    function definitions(namespace) {
        return root._schema[namespace] ?? ({});
    }

    function keyFor(namespace, name) {
        const group = root._keys[namespace];
        return group ? group[name] ?? null : null;
    }

    function definition(namespace, name) {
        const definitions = root._schema[namespace];
        return definitions ? definitions[name] ?? null : null;
    }

    // Bindings depend on the returned key's `value` property only.
    function value(namespace, name) {
        const key = root.keyFor(namespace, name);
        if (key)
            return key.value;

        const def = root.definition(namespace, name);
        if (def)
            return Schema.defaultValue(def);
        if (!root.ready)
            return undefined;

        console.warn("SettingsStore: unknown setting", namespace + "." + name);
        return undefined;
    }

    function setValue(namespace, name, candidate) {
        const key = root.keyFor(namespace, name);
        if (!key) {
            root.lastError = "Unknown setting: " + namespace + "." + name;
            return false;
        }

        const result = Schema.validate(key.definition, candidate, true);
        if (!result.valid) {
            root.lastError = "Invalid value for " + namespace + "." + name;
            console.warn("SettingsStore:", root.lastError);
            return false;
        }

        if (JSON.stringify(key.value) === JSON.stringify(result.value))
            return true;

        key.value = result.value;
        root._revision += 1;
        root.valueChanged(namespace, name, result.value);
        root.dirty = true;
        root.lastError = "";
        root._retryAttempts = 0;

        // Coalesce every change made in this event-loop turn into one atomic
        // write. The zero-delay timer still persists before the next turn, so
        // a shell reload cannot lose the latest value.
        saveTimer.restart();
        return true;
    }

    function reset(namespace, name) {
        const def = root.definition(namespace, name);
        if (!def)
            return false;
        return root.setValue(namespace, name, Schema.defaultValue(def));
    }

    function snapshot() {
        const result = {};
        for (const namespace of Object.keys(root._schema)) {
            const stored = {};
            const extra = root._extra[namespace] || {};
            for (const name of Object.keys(extra))
                stored[name] = extra[name];

            const group = root._keys[namespace] || {};
            for (const name of Object.keys(group))
                stored[name] = group[name].value;

            result[namespace] = stored;
        }

        // Preserve namespaces this build does not know about. This keeps a
        // newer or older shell's settings alive across versions.
        for (const namespace of Object.keys(root._extra)) {
            if (!root._schema[namespace])
                result[namespace] = root._extra[namespace];
        }

        result["$schemaVersion"] = root.schemaVersion;
        return result;
    }

    function serialize() {
        return JSON.stringify(root.snapshot(), null, 2) + "\n";
    }

    function load() {
        if (root.ready || root.loading)
            return;
        root.loading = true;
        root.lastError = "";
        settingsReader.path = root.settingsFile;
    }

    function applyDefaults() {
        for (const namespace of Object.keys(root._schema)) {
            const group = root._keys[namespace];
            for (const name of Object.keys(group))
                group[name].value = Schema.defaultValue(group[name].definition);
        }
    }

    function applyStored(stored) {
        root._extra = {};
        root.applyDefaults();

        if (!stored || typeof stored !== "object")
            return;

        for (const namespace of Object.keys(stored)) {
            if (namespace === "$schemaVersion")
                continue;

            if (!root._schema[namespace]) {
                root._extra[namespace] = stored[namespace];
                continue;
            }

            const values = stored[namespace];
            if (!values || typeof values !== "object")
                continue;

            const group = root._keys[namespace];
            for (const name of Object.keys(values)) {
                const key = group[name];
                if (!key) {
                    if (!root._extra[namespace])
                        root._extra[namespace] = {};
                    root._extra[namespace][name] = values[name];
                    continue;
                }

                const result = Schema.validate(key.definition, values[name], false);
                if (result.valid)
                    key.value = result.value;
            }
        }
    }

    function finishLoad(text) {
        const raw = String(text || "");
        const trimmed = raw.trim();
        let stored = null;
        let needsBackup = false;

        if (trimmed.length > 0) {
            try {
                stored = JSON.parse(trimmed);
            } catch (error) {
                root.lastError = "Could not parse settings: " + error;
                console.warn("SettingsStore:", root.lastError);
                needsBackup = true;
                stored = null;
            }
        }

        if (stored && stored["$schemaVersion"] !== root.schemaVersion) {
            root.lastError = "Settings schema changed; the old file will be backed up.";
            needsBackup = true;
        }

        root.applyStored(stored);
        root.ready = true;
        root.loading = false;
        const serialized = root.serialize();
        root._lastSavedText = raw;
        root.dirty = needsBackup || trimmed.length === 0 || raw !== serialized;

        if (needsBackup)
            root.backupThenSave();
        else if (root.dirty)
            saveTimer.restart();
    }

    function handleLoadFailure(error) {
        root.loading = false;
        const isMissing = error === FileViewError.FileNotFound;
        if (!isMissing) {
            root.lastError = "Could not read settings: " + FileViewError.toString(error);
            console.warn("SettingsStore:", root.lastError);
        }
        // A missing file is a new install. Any other failure still falls back
        // to defaults, but keeps the error visible and lets the user correct
        // permissions before the next save instead of overwriting their file.
        root.applyDefaults();
        root.ready = true;
        root.dirty = isMissing;
        if (isMissing)
            saveTimer.restart();
    }

    function backupThenSave() {
        const text = settingsReader.text();
        if (text.length === 0) {
            root.dirty = true;
            saveTimer.restart();
            return;
        }
        settingsBackup.setText(text);
    }

    function saveNow() {
        if (!root.ready || !root.dirty || root.saving)
            return;

        const text = root.serialize();
        if (text === root._lastSavedText) {
            root.dirty = false;
            root.saving = false;
            return;
        }
        root._inFlightRevision = root._revision;
        root._lastSavedText = text;
        root.saving = true;
        settingsWriter.setText(text);
    }

    function flush() {
        saveTimer.stop();
        root.saveNow();
    }

    Component.onDestruction: root.flush()

    property Timer saveTimer: Timer {
        interval: 0
        repeat: false
        onTriggered: root.saveNow()
    }

    property Timer retryTimer: Timer {
        interval: Math.min(60000, 1000 * Math.pow(2, Math.max(0, root._retryAttempts - 1)))
        repeat: false
        onTriggered: root.saveNow()
    }

    property FileView settingsReader: FileView {
        path: ""
        watchChanges: false
        printErrors: false

        onLoaded: root.finishLoad(settingsReader.text())
        onLoadFailed: error => root.handleLoadFailure(error)
    }

    // Writes use their own FileView. Reusing the reader for setText() can leave
    // the write job queued behind the initial load.
    property FileView settingsWriter: FileView {
        path: root.settingsFile
        atomicWrites: true
        preload: false
        watchChanges: false
        printErrors: false

        onSaved: {
            root.saving = false;
            root._retryAttempts = 0;
            root.dirty = root._revision !== root._inFlightRevision;
            if (root.dirty)
                saveTimer.restart();
        }
        onSaveFailed: error => {
            root.saving = false;
            root._lastSavedText = "";
            root._retryAttempts += 1;
            root.lastError = "Could not save settings: " + FileViewError.toString(error);
            console.warn("SettingsStore:", root.lastError);
            if (root._retryAttempts <= 6)
                retryTimer.restart();
        }
    }

    property FileView settingsBackup: FileView {
        path: root.backupFile
        atomicWrites: true
        preload: false
        watchChanges: false
        printErrors: false

        onSaved: {
            root.lastError = "Settings backup written to " + root.backupFile;
            root.dirty = true;
            saveTimer.restart();
        }
        onSaveFailed: error => {
            root.lastError = "Could not back up the old settings file; it was left untouched: "
                + FileViewError.toString(error);
            root.dirty = false;
        }
    }

    property Component keyComponent: Component {
        SettingsKey {}
    }

    Component.onCompleted: root.registerAll()
}
