pragma Singleton

import QtQuick
import QtCore
import Qt.labs.folderlistmodel
import Quickshell
import Ateria.Files
import Ateria.Wallpaper
import qs.src.core.settings
import qs.src.services.power

// Wallpaper source, cache and playback facade. The native manager owns
// transcoding and image caching; this service owns folder discovery and the
// selected source.
QtObject {
    id: root

    readonly property string defaultFolder: {
        let path = String(StandardPaths.writableLocation(StandardPaths.PicturesLocation));
        if (path.startsWith("file://"))
            path = decodeURIComponent(path.slice(7));
        else if (path.startsWith("file:"))
            path = decodeURIComponent(path.slice(5));
        return path.replace(/\/+$/, "") + "/Wallpapers";
    }
    readonly property string folder: {
        const configured = String(SettingsStore.value("wallpaper", "folder") ?? "").trim();
        return configured.length > 0 ? configured : root.defaultFolder;
    }
    readonly property string selectedFile: String(SettingsStore.value("wallpaper", "selectedFile") ?? "")
    readonly property url bundledSource: Quickshell.shellPath("assets/sora-sagano-Dksk8szLRN0-unsplash.jpg")
    readonly property int revision: WallpaperManager.revision
    readonly property bool busy: WallpaperManager.busy
    readonly property bool visualizer: SettingsStore.value("wallpaper", "visualizer") !== false
    readonly property bool visualizerOnlyWithMedia: SettingsStore.value("wallpaper", "visualizerOnlyWithMedia") === true
    readonly property int visualizerMaxHeightPercent: Math.max(1,
        Math.min(100, Number(SettingsStore.value("wallpaper", "visualizerMaxHeight") ?? 14)))
    readonly property real visualizerHeightRatio: root.visualizerMaxHeightPercent / 100

    // Per-output wallpaper transition state. The visualizer hides while the
    // wallpaper surface is running a shader transition.
    property var transitioningOutputs: ({})
    property int transitionRevision: 0

    function isTransitioning(outputName): bool {
        root.transitionRevision;
        return root.transitioningOutputs[String(outputName ?? "")] === true;
    }

    function setTransitioning(outputName, active): void {
        const key = String(outputName ?? "");
        const nextActive = active === true;
        if ((root.transitioningOutputs[key] === true) === nextActive)
            return;

        const next = Object.assign({}, root.transitioningOutputs);
        if (nextActive)
            next[key] = true;
        else
            delete next[key];
        root.transitioningOutputs = next;
        root.transitionRevision += 1;
    }

    property bool initialized: false
    property string lastError: ""

    readonly property alias wallpapers: model
    readonly property url defaultFile: model.count > 0 ? model.get(0, "fileUrl") : root.bundledSource
    readonly property url source: root.selectedFile.length > 0 ? root.selectedFile : root.defaultFile
    readonly property bool isVideo: WallpaperManager.isVideo(String(root.source))

    readonly property int largestScreenWidth: {
        let largest = 0;
        for (const screen of Quickshell.screens)
            largest = Math.max(largest, Math.round(screen.width * screen.devicePixelRatio));
        return largest > 0 ? largest : 1920;
    }
    readonly property int largestScreenHeight: {
        let largest = 0;
        for (const screen of Quickshell.screens)
            largest = Math.max(largest, Math.round(screen.height * screen.devicePixelRatio));
        return largest > 0 ? largest : 1080;
    }

    function normalizedFolderUrl(path): string {
        const value = String(path ?? "");
        if (value.length === 0)
            return "";
        if (value.startsWith("file:") || value.startsWith("qrc:") || !value.startsWith("/"))
            return value;
        return "file://" + value;
    }

    function configureNativeService() {
        WallpaperManager.configure(Quickshell.cachePath("video-wallpapers"),
                                   Quickshell.cachePath("image-wallpapers"));
        WallpaperManager.setPowerState(PowerService.powerSaver, PowerService.onBattery);
    }

    function initialize() {
        if (root.initialized)
            return;
        root.initialized = true;
        root.configureNativeService();
        root.prepareCurrentImage();
        root.scheduleVideoReconcile();
    }

    function prepareCurrentImage() {
        if (!root.initialized)
            return;
        WallpaperManager.prepareImage(String(root.source),
                                      root.largestScreenWidth,
                                      root.largestScreenHeight);
    }

    function videoSources(): var {
        const sources = [];
        for (let index = 0; index < model.count; ++index) {
            const url = String(model.get(index, "fileUrl"));
            if (WallpaperManager.isVideo(url))
                sources.push(url);
        }
        return sources;
    }

    function scheduleVideoReconcile() {
        if (!root.initialized)
            return;
        videoReconcileTimer.restart();
    }

    function reconcileVideos() {
        WallpaperManager.reconcile(root.videoSources(),
                                   root.largestScreenWidth,
                                   root.largestScreenHeight,
                                   String(root.source));
    }

    function playbackSource(): url {
        // Re-evaluate when the native cache publishes an entry update.
        root.revision;

        const value = String(root.source);
        if (WallpaperManager.isVideo(value)) {
            const cached = WallpaperManager.playbackSource(value);
            return cached.length > 0 ? cached : "";
        }
        if (WallpaperManager.isImage(value) && WallpaperManager.isLocalFile(value)) {
            const cached = WallpaperManager.imagePlaybackSource(value);
            // Never decode the oversized original while the display-sized
            // cache is being prepared. The empty pending source keeps the
            // current wallpaper visible, then swaps to the cache exactly once.
            return cached.length > 0 ? cached : "";
        }
        return value;
    }

    function isVideoSource(value): bool {
        return WallpaperManager.isVideo(String(value));
    }

    function isImageSource(value): bool {
        return WallpaperManager.isImage(String(value));
    }

    function entryFor(value): var {
        root.revision;
        const entry = WallpaperManager.entryFor(String(value));
        return entry.status === undefined ? null : entry;
    }

    function isSelectable(value): bool {
        root.revision;
        return WallpaperManager.isSelectable(String(value));
    }

    function select(value): bool {
        return SettingsStore.setValue("wallpaper", "selectedFile", String(value));
    }

    function clearSelection(): bool {
        return SettingsStore.setValue("wallpaper", "selectedFile", "");
    }

    function rebuildCache(): void {
        WallpaperManager.rebuild();
    }

    function expeditePendingWork(): void {
        WallpaperManager.expeditePendingWork();
    }

    function setSelectedFile(value): bool {
        return root.select(value);
    }

    // Delete the wallpaper file from disk. When the applied wallpaper is the
    // one being deleted, switch the selection to the neighbouring card before
    // it disappears from the model so the desktop never points at a missing
    // file. FolderListModel watches the folder and removes the card itself.
    function deleteWallpaper(value): bool {
        const source = String(value ?? "");
        if (source.length === 0 || !WallpaperManager.isLocalFile(source)) {
            root.lastError = qsTr("This wallpaper is not a local file.");
            return false;
        }

        const path = WallpaperManager.localPath(source);
        if (path.length === 0) {
            root.lastError = qsTr("This wallpaper has no file path.");
            return false;
        }

        const selected = String(root.selectedFile);
        const selectedPath = selected.length > 0
            ? WallpaperManager.localPath(selected) : "";
        const wasSelected = selected === source
            || (selectedPath.length > 0 && selectedPath === path);

        let replacement = "";
        if (wasSelected) {
            let index = -1;
            for (let candidate = 0; candidate < model.count; ++candidate) {
                const candidateUrl = String(model.get(candidate, "fileUrl"));
                if (candidateUrl === source
                        || WallpaperManager.localPath(candidateUrl) === path) {
                    index = candidate;
                    break;
                }
            }
            let nextIndex = -1;
            if (index >= 0) {
                if (model.count > 1)
                    nextIndex = index < model.count - 1 ? index + 1 : index - 1;
            } else if (model.count > 0) {
                nextIndex = 0;
            }
            if (nextIndex >= 0 && nextIndex < model.count)
                replacement = String(model.get(nextIndex, "fileUrl"));
        }

        if (!Files.removeFile(path)) {
            root.lastError = Files.lastError.length > 0
                ? Files.lastError : qsTr("Could not delete the wallpaper.");
            return false;
        }

        root.lastError = "";
        if (wasSelected) {
            if (replacement.length > 0)
                root.setSelectedFile(replacement);
            else
                root.clearSelection();
        }
        root.scheduleVideoReconcile();
        return true;
    }

    function statusText(source): string {
        root.revision;
        const entry = root.entryFor(source);
        if (entry === null)
            return "Checking video";
        switch (String(entry.status ?? "")) {
        case "queued":
            if (PowerService.powerSaver)
                return "Waiting for balanced power mode";
            if (PowerService.onBattery && String(source) !== String(root.source))
                return "Waiting for external power";
            return "Queued for conversion";
        case "converting":
            return "Converting " + Math.round(Number(entry.progress ?? 0) * 100) + "%";
        case "invalid":
            return "Video cannot be prepared";
        case "failed":
            return "Conversion failed";
        default:
            return "";
        }
    }

    readonly property var knownSources: WallpaperManager.knownSources

    function setFolder(value): bool {
        return SettingsStore.setValue("wallpaper", "folder", String(value));
    }

    property FolderListModel model: FolderListModel {
        id: model

        folder: root.normalizedFolderUrl(root.folder)
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.mp4", "*.webm", "*.mkv", "*.gif"]
        showDirs: false
        caseSensitive: false
    }

    property Timer videoReconcileTimer: Timer {
        interval: 300
        repeat: false
        onTriggered: root.reconcileVideos()
    }

    property Connections powerConnections: Connections {
        target: PowerService
        function onPowerSaverChanged() {
            WallpaperManager.setPowerState(PowerService.powerSaver, PowerService.onBattery);
            root.scheduleVideoReconcile();
        }
        function onOnBatteryChanged() {
            WallpaperManager.setPowerState(PowerService.powerSaver, PowerService.onBattery);
            root.scheduleVideoReconcile();
        }
    }

    property Connections modelConnections: Connections {
        target: model
        function onCountChanged() {
            root.prepareCurrentImage();
            root.scheduleVideoReconcile();
        }
        function onStatusChanged() {
            root.prepareCurrentImage();
            root.scheduleVideoReconcile();
        }
    }

    property Connections settingsConnections: Connections {
        target: SettingsStore
        function onValueChanged(namespace, key) {
            if (namespace !== "wallpaper")
                return;
            if (key !== "selectedFile" && key !== "folder")
                return;
            root.prepareCurrentImage();
            root.scheduleVideoReconcile();
        }
    }

    Component.onCompleted: root.initialize()
}
