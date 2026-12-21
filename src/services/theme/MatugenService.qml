pragma Singleton

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import Ateria.Files
import Ateria.Wallpaper
import qs.src.core.settings
import qs.src.services.wallpaper
import "MatugenParser.js" as MatugenParser

// Generates the Material palette from the current wallpaper through the native
// single-flight Matugen runner. The generated roles replace ThemeService's
// fallback schemes.
QtObject {
    id: root

    readonly property string source: String(WallpaperService.source)
    readonly property bool video: WallpaperService.isVideo
    readonly property string imagePath: {
        if (!root.video)
            return WallpaperManager.localPath(root.source);

        // Video palettes use the prepared thumbnail; wait for it rather than
        // asking Matugen to decode a frame.
        const entry = WallpaperService.entryFor(root.source);
        const thumbnail = entry ? String(entry.thumbnailSource ?? "") : "";
        return thumbnail.length > 0 ? WallpaperManager.localPath(thumbnail) : "";
    }
    readonly property string schemeType: {
        switch (SettingsStore.value("appearance", "paletteStyle")) {
        case "vibrant": return "scheme-vibrant";
        case "expressive": return "scheme-expressive";
        case "neutral": return "scheme-neutral";
        default: return "scheme-tonal-spot";
        }
    }
    readonly property bool busy: MatugenRunner.running
    readonly property string stateDirectory: {
        let path = String(StandardPaths.writableLocation(StandardPaths.GenericStateLocation));
        if (path.startsWith("file://"))
            path = decodeURIComponent(path.slice(7));
        else if (path.startsWith("file:"))
            path = decodeURIComponent(path.slice(5));
        return path.replace(/\/+$/, "") + "/ateria";
    }
    readonly property string cacheFile: root.stateDirectory + "/theme-palette.json"

    property bool initialized: false
    property bool cacheLoaded: false
    property bool cacheApplied: false
    property string cachedSource: ""
    property string cachedScheme: ""
    property bool pending: false
    property int requestCounter: 0
    property int _retryAttempts: 0
    property string requestId: ""
    property string lastError: ""

    function initialize() {
        if (root.initialized)
            return;
        root.initialized = true;
        root.loadCache();
    }

    function loadCache() {
        cacheView.path = root.cacheFile;
    }

    function applyCache(text) {
        root.cacheLoaded = true;
        const trimmed = String(text || "").trim();
        if (trimmed.length === 0) {
            root.request();
            return;
        }

        try {
            const document = JSON.parse(trimmed);
            if (document.version !== 1
                    || document.source !== root.source
                    || document.schemeType !== root.schemeType) {
                root.request();
                return;
            }
            const parsed = MatugenParser.parseSchemes(document.light, document.dark);
            if (!parsed.valid) {
                root.request();
                return;
            }
            ThemeService.setGeneratedSchemes(parsed.light, parsed.dark);
            root.cachedSource = document.source;
            root.cachedScheme = document.schemeType;
            root.cacheApplied = true;
            root.lastError = "";
        } catch (error) {
            root.lastError = "Could not restore the palette cache.";
        }
        root.request();
    }

    function saveCache(light, dark) {
        if (!Files.mkpath(root.stateDirectory))
            return;
        cacheView.setText(JSON.stringify({
            "version": 1,
            "source": root.source,
            "schemeType": root.schemeType,
            "light": light,
            "dark": dark
        }, null, 2) + "\n");
    }

    function request() {
        if (!root.initialized || !root.cacheLoaded)
            return;
        if (root.cacheApplied
                && root.cachedSource === root.source
                && root.cachedScheme === root.schemeType)
            return;
        requestTimer.restart();
    }

    function run() {
        if (!root.initialized)
            return;
        if (MatugenRunner.running) {
            root.pending = true;
            return;
        }
        if (root.imagePath.length === 0) {
            // A video thumbnail may still be generating; back off and stop
            // retrying if it never arrives.
            if (root._retryAttempts < 6) {
                root._retryAttempts += 1;
                retryTimer.interval = Math.min(30000, 1500 * Math.pow(2, root._retryAttempts - 1));
                retryTimer.restart();
            }
            return;
        }

        root._retryAttempts = 0;
        root.pending = false;
        root.requestId = "palette-" + (++root.requestCounter);
        root.lastError = "";
        if (!MatugenRunner.generate(Quickshell.shellPath("tools/ateria-matugen"),
                                    root.imagePath,
                                    Quickshell.shellPath("matugen/config.toml"),
                                    root.requestId,
                                    root.schemeType)) {
            root.lastError = "Could not start Matugen.";
        }
    }

    property Timer requestTimer: Timer {
        interval: 300
        repeat: false
        onTriggered: root.run()
    }

    property Timer retryTimer: Timer {
        interval: 1500
        repeat: false
        onTriggered: root.run()
    }

    property Connections runnerConnections: Connections {
        target: MatugenRunner
        function onFinished(requestId, exitCode, standardOutput, standardError) {
            if (requestId !== root.requestId)
                return;

            if (exitCode !== 0) {
                root.lastError = String(standardError || "").trim() || "Matugen failed.";
                ThemeService.notice = root.lastError;
                if (root.pending)
                    root.request();
                return;
            }

            const parsed = MatugenParser.parse(standardOutput);
            if (!parsed.valid) {
                root.lastError = parsed.error;
                ThemeService.notice = root.lastError;
            } else {
                ThemeService.setGeneratedSchemes(parsed.light, parsed.dark);
                root.cachedSource = root.source;
                root.cachedScheme = root.schemeType;
                root.cacheApplied = true;
                root.lastError = "";
                ThemeService.notice = "";
                root.saveCache(parsed.light, parsed.dark);
            }

            if (root.pending)
                root.request();
        }
    }

    onSourceChanged: {
        root.cacheApplied = false;
        root._retryAttempts = 0;
        retryTimer.stop();
        root.request();
    }
    onSchemeTypeChanged: {
        root.cacheApplied = false;
        root._retryAttempts = 0;
        retryTimer.stop();
        root.request();
    }

    property FileView cacheView: FileView {
        path: ""
        atomicWrites: true
        watchChanges: false
        printErrors: false

        onLoaded: root.applyCache(cacheView.text())
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound)
                console.warn("MatugenService: could not read palette cache:", FileViewError.toString(error));
            root.cacheLoaded = true;
            root.request();
        }
        onSaveFailed: error => console.warn("MatugenService: could not save palette cache:", FileViewError.toString(error))
    }

    Component.onCompleted: root.initialize()
}
