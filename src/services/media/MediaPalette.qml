pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Ateria.Files
import "../theme/MatugenParser.js" as MatugenParser

// Material You palette extracted from the active track's artwork.
//
// Local files are read directly. Remote artwork is downloaded with curl using
// argv only (never a shell), HTTPS only, with strict size/time limits, then
// deleted after extraction.
Singleton {
    id: root

    readonly property var fallback: ({
            "primary": "#e7e2d9",
            "onPrimary": "#1d1b18",
            "primaryContainer": "#3a342b",
            "onPrimaryContainer": "#ffdea4",
            "surface": "#1a1815",
            "surfaceContainerHigh": "#2b2724",
            "surfaceContainerHighest": "#3a342b",
            "onSurface": "#f5f1e9",
            "onSurfaceVariant": "#a8a39b",
            "outline": "#8f8a83"
        })

    readonly property string cacheDirectory: Quickshell.cachePath("media-artwork")
    readonly property bool busy: downloadProcess.running || paletteProcess.running

    property var colors: root.fallback
    property string artworkKey: ""
    property string extractedUrl: ""
    property bool extractionFailed: false
    property int failureCount: 0

    property bool active: false
    property int _requestToken: 0
    property int _pendingToken: 0
    property int _paletteToken: 0
    property string _pendingUrl: ""
    property string _pendingPath: ""
    property string _temporaryPath: ""
    property string _queuedAction: ""

    function setActive(active: bool): void {
        if (root.active === active)
            return;
        root.active = active;
        if (active)
            root.schedule();
        else
            paletteDebounce.stop();
    }

    function localPath(url: string): string {
        const value = String(url || "");
        if (value.startsWith("file://"))
            return decodeURIComponent(value.slice(7));
        if (value.startsWith("/"))
            return value;
        return "";
    }

    function isRemote(url: string): bool {
        return /^https:\/\//i.test(String(url || ""));
    }

    function cachePathFor(url: string): string {
        // Stable, short filename. The full URL is kept in `extractedUrl` for
        // change detection; the hash only names the temporary cache file.
        let hash = 2166136261;
        const value = String(url);
        for (let index = 0; index < value.length; ++index) {
            hash ^= value.charCodeAt(index);
            hash = Math.imul(hash, 16777619);
        }
        return root.cacheDirectory + "/" + (hash >>> 0).toString(16)
            + "-" + value.length.toString(16) + ".artwork";
    }

    function schedule(): void {
        if (!root.active)
            return;
        paletteDebounce.restart();
    }

    function stopRunning(): void {
        root._queuedAction = "";
        if (downloadProcess.running)
            downloadProcess.running = false;
        if (paletteProcess.running)
            paletteProcess.running = false;
    }

    function cleanup(path: string): void {
        if (path.length === 0)
            return;
        Files.removeFile(path);
    }

    function refresh(force): void {
        const trackKey = MprisService.trackKey;
        const url = String(MprisService.artworkUrl || "");
        const path = root.localPath(url);

        if (trackKey.length === 0) {
            root.stopRunning();
            root._requestToken += 1;
            root.artworkKey = "";
            root.extractedUrl = "";
            root.extractionFailed = false;
            root.failureCount = 0;
            retryTimer.stop();
            root.colors = root.fallback;
            return;
        }

        const sameArtwork = trackKey === root.artworkKey && url === root.extractedUrl;
        if (force !== true && sameArtwork) {
            if (!root.extractionFailed || root.busy || retryTimer.running)
                return;
        }

        root.stopRunning();
        if (root._temporaryPath.length > 0) {
            root.cleanup(root._temporaryPath);
            root._temporaryPath = "";
        }
        root._requestToken += 1;
        const token = root._requestToken;
        root._pendingToken = token;

        if (!sameArtwork) {
            root.artworkKey = trackKey;
            root.extractedUrl = url;
            root.failureCount = 0;
            retryTimer.stop();
        }
        root.extractionFailed = false;

        if (path.length > 0) {
            root._pendingPath = "";
            root.runMatugen(path, false, token);
            return;
        }

        if (root.isRemote(url)) {
            root._pendingUrl = url;
            root._pendingPath = root.cachePathFor(url);
            root._temporaryPath = root._pendingPath;
            if (!Files.mkpath(root.cacheDirectory)) {
                root.failExtraction();
                return;
            }
            if (downloadProcess.running) {
                root._queuedAction = "download";
                return;
            }
            root.startDownload();
            return;
        }

        root.colors = root.fallback;
    }

    function startDownload(): void {
        downloadProcess.exec([
            "curl", "-fsSL",
            "--proto", "=https",
            "--connect-timeout", "10",
            "--max-time", "20",
            "--max-filesize", "8388608",
            "--output", root._pendingPath,
            root._pendingUrl
        ]);
    }

    function runMatugen(path: string, temporary: bool, token: int): void {
        root._pendingPath = path;
        root._temporaryPath = temporary ? path : "";
        root._paletteToken = token;
        if (paletteProcess.running) {
            root._queuedAction = "matugen";
            return;
        }
        paletteProcess.exec([
            "matugen", "image", path,
            "--json", "hex",
            "--prefer", "saturation",
            "--mode", "dark",
            "--dry-run"
        ]);
    }

    function failExtraction(): void {
        root.colors = root.fallback;
        root.extractionFailed = true;
        root.cleanup(root._temporaryPath);
        root._temporaryPath = "";

        if (root.artworkKey.length === 0 || root.extractedUrl.length === 0)
            return;
        if (root.failureCount >= 2)
            return;
        root.failureCount += 1;
        retryTimer.interval = Math.min(300000, 2000 * Math.pow(2, root.failureCount - 1));
        retryTimer.restart();
    }

    function retryNow(): void {
        if (!root.extractionFailed || root.artworkKey.length === 0 || root.extractedUrl.length === 0)
            return;
        retryTimer.stop();
        root.failureCount = 0;
        root.refresh(true);
    }

    function parse(text: string, exitCode: int, token: int): void {
        if (token !== root._requestToken)
            return;

        const temporary = root._temporaryPath;
        root._temporaryPath = "";
        if (temporary.length > 0)
            root.cleanup(temporary);

        if (exitCode !== 0) {
            root.failExtraction();
            return;
        }

        const parsed = MatugenParser.parse(String(text));
        if (!parsed.valid) {
            root.failExtraction();
            return;
        }

        const scheme = parsed.dark;
        root.colors = {
            "primary": scheme.primary,
            "onPrimary": scheme.onPrimary,
            "primaryContainer": scheme.primaryContainer,
            "onPrimaryContainer": scheme.onPrimaryContainer,
            "surface": scheme.surface,
            "surfaceContainerHigh": scheme.surfaceContainerHigh,
            "surfaceContainerHighest": scheme.surfaceContainerHighest,
            "onSurface": scheme.onSurface,
            "onSurfaceVariant": scheme.onSurfaceVariant,
            "outline": scheme.outline
        };
    }

    property Timer paletteDebounce: Timer {
        interval: 150
        repeat: false
        onTriggered: root.refresh(false)
    }

    property Timer retryTimer: Timer {
        repeat: false
        onTriggered: root.refresh(true)
    }

    property Process downloadProcess: Process {
        onExited: (exitCode, exitStatus) => {
            if (root._queuedAction === "download") {
                root._queuedAction = "";
                root.startDownload();
                return;
            }
            if (root._pendingToken !== root._requestToken)
                return;
            if (exitCode !== 0) {
                root.failExtraction();
                return;
            }
            root.runMatugen(root._pendingPath, true, root._pendingToken);
        }
    }

    property Process paletteProcess: Process {
        stdout: StdioCollector {
            id: paletteOutput
            waitForEnd: true
        }
        onExited: (exitCode, exitStatus) => {
            if (root._queuedAction === "matugen") {
                root._queuedAction = "";
                paletteProcess.exec([
                    "matugen", "image", root._pendingPath,
                    "--json", "hex",
                    "--prefer", "saturation",
                    "--mode", "dark",
                    "--dry-run"
                ]);
                return;
            }
            root.parse(paletteOutput.text, exitCode, root._paletteToken);
        }
    }

    property Connections artworkConnections: Connections {
        target: MprisService
        function onArtworkUrlChanged() { root.schedule(); }
        function onTrackKeyChanged() { root.schedule(); }
    }
}
