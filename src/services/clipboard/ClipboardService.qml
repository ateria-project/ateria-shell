pragma Singleton

import QtQuick
import Quickshell
import qs.src.core.settings
import Ateria.Clipboard

// Clipboard history backed by the native clipboard store. The shell watches
// the Wayland clipboard itself, so no cliphist or wl-clipboard processes are
// involved.
Singleton {
    id: root

    readonly property ClipboardHistory history: ClipboardHistory
    readonly property bool captureEnabled: SettingsStore.value("clipboard", "captureEnabled") !== false
    readonly property bool capturing: history.capturing
    readonly property bool busy: false
    readonly property bool available: history.available
    readonly property string lastError: history.lastError
    // The native store returns a QVariantList, which QML exposes as an
    // array-like sequence rather than a JS array. Normalize it so consumers
    // (Array.isArray checks, spread-free helpers) get plain arrays.
    readonly property var entries: {
        const source = root.history.entries;
        if (!source)
            return [];
        if (Array.isArray(source))
            return source;
        const list = [];
        for (let i = 0; i < source.length; i++)
            list.push(source[i]);
        return list;
    }

    property bool initialized: false
    property bool viewActive: false
    property bool loading: false

    signal entryCopied(var entry)
    signal entryDeleted(var entry)
    signal historyCleared()
    signal operationFailed(string operation, string message)

    onCaptureEnabledChanged: history.captureEnabled = root.captureEnabled

    function initialize() {
        if (root.initialized)
            return;

        root.initialized = true;
        root.history.captureEnabled = root.captureEnabled;
    }

    function setViewActive(active) {
        const nextActive = Boolean(active);
        if (root.viewActive === nextActive)
            return;

        root.viewActive = nextActive;
        ClipboardThumbnails.setActive(nextActive);
    }

    function refresh() {
        // Entries are a live binding on the native store; nothing to reload.
    }

    function copy(entry): bool {
        if (!root.isValidEntry(entry))
            return false;
        if (!root.history.copy(entry.id))
            return false;

        root.entryCopied(entry);
        return true;
    }

    function remove(entry): bool {
        if (!root.isValidEntry(entry))
            return false;
        if (!root.history.remove(entry.id))
            return false;

        root.entryDeleted(entry);
        return true;
    }

    function clear(): bool {
        root.history.clear();
        ClipboardThumbnails.clear();
        root.historyCleared();
        return true;
    }

    function isValidEntry(entry): bool {
        return entry !== null && entry !== undefined
            && entry.id !== undefined && entry.id !== null;
    }

    Connections {
        target: root.history

        function onOperationFailed(operation, message) {
            root.operationFailed(operation, message);
        }
    }
}
