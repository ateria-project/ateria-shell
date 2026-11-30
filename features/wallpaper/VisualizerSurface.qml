import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.features.wallpaper.components
import qs.platform.audio
import qs.platform.power
import qs.platform.session
import qs.platform.wallpaper
import qs.platform.workspace
import qs.theme

/*
 * Thin, click-through surface for the desktop audio visualizer.
 *
 * Keeping the bars out of the full-screen wallpaper window means only this
 * strip is repainted at 60 Hz. The wallpaper window can stay frozen on a
 * static image. The fill is sampled from the wallpaper's bottom edge, using
 * the still image or the cached video thumbnail.
 */
PanelWindow {
    id: root

    readonly property real screenWidth: root.screen ? Number(root.screen.width) : 1920
    readonly property real screenHeight: root.screen ? Number(root.screen.height) : 1080
    readonly property int surfacePadding: 16
    readonly property real surfaceHeight: root.screenHeight * 0.12 + root.surfacePadding

    // The setting change is applied one event-loop turn later so a settings
    // switch can finish its release animation before the visualizer updates.
    property bool visualizerEnabled: true

    readonly property var workspaceView: WorkspaceService.viewForOutput(root.screen ? root.screen.name : "", 1)
    readonly property bool visualizerWanted: root.visualizerEnabled
        && !PowerService.powerSaver
        && !SessionService.suspending
        && (root.workspaceView?.visibleWindows ?? []).every(windowData => windowData.floating)
    readonly property bool visualizerActive: root.visualizerWanted && !SessionService.locked
    property bool visualizerAcquired: false

    readonly property string wallpaperSource: String(WallpaperController.source ?? "")
    readonly property bool wallpaperIsVideo: WallpaperCacheService.isVideo(root.wallpaperSource)
    readonly property string thumbnailSource: {
        if (!root.wallpaperIsVideo)
            return "";

        const entry = WallpaperCacheService.entryFor(root.wallpaperSource);
        return entry !== null && entry.thumbnailStatus === "ready"
            ? String(entry.thumbnailSource ?? "")
            : "";
    }
    readonly property url fillUrl: root.wallpaperIsVideo
        ? root.thumbnailSource
        : WallpaperController.playbackSource
    property url currentFillUrl: ""
    property url previousFillUrl: ""
    property real fillFade: 1
    readonly property bool fillReady: (String(root.currentFillUrl).length > 0
            && currentFillImage.status === Image.Ready)
        || (String(root.previousFillUrl).length > 0
            && previousFillImage.status === Image.Ready)

    onFillUrlChanged: {
        if (currentFillImage)
            root.syncFillUrl();
    }

    function syncFillUrl(): void {
        const next = root.fillUrl;
        if (String(next).length === 0 || String(next) === String(root.currentFillUrl))
            return;

        root.previousFillUrl = root.currentFillUrl;
        root.currentFillUrl = next;
        root.fillFade = String(root.previousFillUrl).length > 0 ? 0 : 1;

        if (currentFillImage.status === Image.Ready)
            root.startFillFade();
    }

    function startFillFade(): void {
        if (String(root.previousFillUrl).length === 0
                || String(root.previousFillUrl) === String(root.currentFillUrl)) {
            root.fillFade = 1;
            root.previousFillUrl = "";
            return;
        }

        fillFadeAnim.restart();
    }

    implicitHeight: Math.ceil(root.surfaceHeight)
    color: "transparent"
    surfaceFormat.opaque: false
    // Keep the layer surface mapped. Hiding a Window while a settings switch
    // is animating can tear down the scene graph mid-binding and crash Qt.
    mask: clickThrough

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.exclusiveZone: 0
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "ateria-shell-visualizer"

    anchors {
        left: true
        right: true
        bottom: true
    }

    Region {
        id: clickThrough
    }

    // Bottom strip of the wallpaper, used as the bar fill source.
    Item {
        id: fillSource

        anchors.fill: parent
        clip: true
        visible: root.fillReady

        Image {
            id: previousFillImage

            width: root.screenWidth
            height: root.screenHeight
            y: -(root.screenHeight - root.height)
            source: root.previousFillUrl
            sourceSize: Qt.size(root.screenWidth, root.screenHeight)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            opacity: String(root.previousFillUrl).length > 0 ? 1 - root.fillFade : 0
        }

        Image {
            id: currentFillImage

            width: root.screenWidth
            height: root.screenHeight
            y: -(root.screenHeight - root.height)
            source: root.currentFillUrl
            sourceSize: Qt.size(root.screenWidth, root.screenHeight)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            opacity: root.fillFade

            onStatusChanged: {
                if (status === Image.Ready)
                    root.startFillFade();
            }
        }
    }

    NumberAnimation {
        id: fillFadeAnim

        target: root
        property: "fillFade"
        from: 0
        to: 1
        duration: Motion.scaledDuration(900)
        easing.type: Easing.InOutCubic
        onFinished: {
            root.previousFillUrl = "";
            root.fillFade = 1;
            visualizer.refreshFill();
        }
    }

    AudioVisualizer {
        id: visualizer

        anchors.fill: parent
        active: root.visualizerActive
        screenHeight: root.screenHeight
        values: CavaService.values
        blurSource: root.fillReady ? fillSource : null
        blurSourceRect: Qt.rect(0, 0, fillSource.width, fillSource.height)
        hideBlurSource: true
        blurSourceLive: root.fillFade < 1 && currentFillImage.status === Image.Ready
    }

    function syncVisualizer(): void {
        if (root.visualizerActive) {
            visualizerReleaseTimer.stop();

            if (!root.visualizerAcquired) {
                root.visualizerAcquired = true;
                CavaService.acquire();
            }
            return;
        }

        if (root.visualizerWanted)
            return;

        if (root.visualizerAcquired && !visualizerReleaseTimer.running)
            visualizerReleaseTimer.restart();
    }

    Component.onCompleted: {
        root.syncFillUrl();
        root.visualizerEnabled = WallpaperSettings.visualizer;
        root.syncVisualizer();
    }
    Component.onDestruction: {
        if (root.visualizerAcquired)
            CavaService.release();
    }

    onVisualizerActiveChanged: root.syncVisualizer()
    onVisualizerWantedChanged: root.syncVisualizer()

    Connections {
        target: WallpaperSettings

        function onVisualizerChanged(): void {
            Qt.callLater(() => {
                root.visualizerEnabled = WallpaperSettings.visualizer;
            });
        }
    }

    Connections {
        target: SessionService

        function onLockedChanged(): void {
            if (SessionService.locked || !root.visualizerWanted)
                return;
            CavaService.restart();
        }

        function onSuspendingChanged(): void {
            if (SessionService.suspending || !root.visualizerWanted)
                return;
            CavaService.restart();
        }
    }

    Timer {
        id: visualizerReleaseTimer

        interval: visualizer.collapseDuration + 16
        repeat: false
        onTriggered: {
            if (root.visualizerActive || root.visualizerWanted)
                return;

            root.visualizerAcquired = false;
            CavaService.release();
        }
    }
}
