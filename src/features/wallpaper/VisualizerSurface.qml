import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.src.features.wallpaper.components
import qs.src.services.audio
import qs.src.services.media
import qs.src.services.power
import qs.src.services.home
import qs.src.services.session
import qs.src.services.wallpaper
import qs.src.services.workspace
import qs.src.design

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
    // Shared by the surface height and the bars so a taller visualizer cannot
    // be clipped by its own window.
    readonly property real barHeightRatio: WallpaperService.visualizerHeightRatio
    readonly property real surfaceHeight: root.screenHeight * root.barHeightRatio + root.surfacePadding
    readonly property string outputName: root.screen ? String(root.screen.name ?? "") : ""
    // Collapse the bars instead of moving the whole surface.
    readonly property real collapsedBarScale: 0

    // The setting change is applied one event-loop turn later so a settings
    // switch can finish its release animation before the visualizer updates.
    property bool visualizerEnabled: true

    readonly property var workspaceView: WorkspaceService.viewForOutput(root.screen ? root.screen.name : "", 1)
    readonly property bool visualizerWanted: root.visualizerEnabled
        && !PowerService.powerSaver
        && !SessionService.suspending
        // The home screen owns the wallpaper while its grid is being edited.
        && HomeService.editingScreen !== root.outputName
        && (!WallpaperService.visualizerOnlyWithMedia || MprisService.isPlaying)
        && (root.workspaceView?.visibleWindows ?? []).every(windowData => windowData.floating)
    readonly property bool visualizerActive: root.visualizerWanted && !SessionService.locked
    property bool visualizerAcquired: false

    readonly property string wallpaperSource: String(WallpaperService.source ?? "")
    readonly property bool wallpaperIsVideo: WallpaperService.isVideoSource(root.wallpaperSource)
    readonly property string thumbnailSource: {
        if (!root.wallpaperIsVideo)
            return "";

        const entry = WallpaperService.entryFor(root.wallpaperSource);
        return entry !== null && entry.thumbnailStatus === "ready"
            ? String(entry.thumbnailSource ?? "")
            : "";
    }
    readonly property url fillUrl: root.wallpaperIsVideo
        ? root.thumbnailSource
        : WallpaperService.playbackSource()
    property url currentFillUrl: ""
    property url pendingFillUrl: ""
    readonly property bool fillReady: String(root.currentFillUrl).length > 0
        && currentFillImage.status === Image.Ready
    readonly property bool wallpaperTransitioning: {
        WallpaperService.transitionRevision;
        return WallpaperService.isTransitioning(root.outputName);
    }

    onFillUrlChanged: root.syncFillUrl()

    function syncFillUrl(): void {
        const next = String(root.fillUrl);
        if (next.length === 0)
            return;

        if (next === String(root.currentFillUrl)) {
            root.pendingFillUrl = "";
            return;
        }

        // Hold the new wallpaper strip until the bars have collapsed. The
        // callLater lets the wallpaper surface publish its transition state
        // first when both react to the same source change.
        root.pendingFillUrl = next;
        Qt.callLater(root.tryApplyFill);
    }

    function tryApplyFill(): void {
        if (String(root.pendingFillUrl).length === 0)
            return;
        if (root.wallpaperTransitioning)
            return;
        if (String(root.pendingFillUrl) === String(root.currentFillUrl)) {
            root.pendingFillUrl = "";
            return;
        }

        root.flushPendingFill();
    }

    function flushPendingFill(): void {
        const next = String(root.pendingFillUrl);
        if (next.length === 0)
            return;

        root.pendingFillUrl = "";
        if (next === String(root.currentFillUrl))
            return;

        root.currentFillUrl = next;
        if (currentFillImage.status === Image.Ready)
            visualizer.refreshFill();
    }

    function setBarsCollapsed(collapsed: bool): void {
        const target = collapsed ? root.collapsedBarScale : 1;
        if (!barHeightAnim.running && Math.abs(visualizer.barHeightScale - target) < 0.0001) {
            if (collapsed)
                root.flushPendingFill();
            return;
        }

        barHeightAnim.stop();
        barHeightAnim.to = target;
        barHeightAnim.restart();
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

    // Bottom strip of the wallpaper, used as the bar fill source. It keeps
    // the old color until the bars have finished collapsing.
    Item {
        id: fillSource

        property bool isVideo: root.wallpaperIsVideo

        anchors.fill: parent
        clip: true
        visible: root.fillReady

        Image {
            id: currentFillImage

            width: root.screenWidth
            height: root.screenHeight
            y: -(root.screenHeight - root.height)
            source: root.fillReady ? root.currentFillUrl : ""
            // Immediately downsampled to 0.4x and blurred by AudioVisualizer.
            sourceSize: Qt.size(Math.max(1, Math.round(root.screenWidth * 0.5)),
                                Math.max(1, Math.round(root.screenHeight * 0.5)))
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            onStatusChanged: {
                if (status === Image.Ready)
                    visualizer.refreshFill();
            }
        }
    }

    AudioVisualizer {
        id: visualizer

        anchors.fill: parent
        active: root.visualizerActive
        screenHeight: root.screenHeight
        barHeightRatio: root.barHeightRatio
        values: CavaService.values
        blurSource: root.fillReady ? fillSource : null
        blurSourceRect: Qt.rect(0, 0, fillSource.width, fillSource.height)
        hideBlurSource: true
    }

    Timer {
        id: expandTimer

        interval: 80
        repeat: false
        onTriggered: {
            if (root.wallpaperTransitioning)
                return;

            root.flushPendingFill();
            root.setBarsCollapsed(false);
        }
    }

    NumberAnimation {
        id: barHeightAnim

        target: visualizer
        property: "barHeightScale"
        duration: Motion.durationExpressiveSlowSpatial
        easing.type: Easing.InOutCubic
        onFinished: {
            // Commit the new wallpaper strip only once the bars are down.
            if (root.wallpaperTransitioning)
                root.flushPendingFill();
        }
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
        root.setBarsCollapsed(root.wallpaperTransitioning);
        root.visualizerEnabled = WallpaperService.visualizer;
        root.syncVisualizer();
    }
    Component.onDestruction: {
        if (root.visualizerAcquired)
            CavaService.release();
    }

    onWallpaperTransitioningChanged: {
        if (root.wallpaperTransitioning) {
            expandTimer.stop();
            root.setBarsCollapsed(true);
            return;
        }

        // A cache update can replace the source for one frame and restart the
        // transition immediately. Wait briefly before revealing the bars.
        expandTimer.restart();
    }

    onVisualizerActiveChanged: root.syncVisualizer()
    onVisualizerWantedChanged: root.syncVisualizer()

    Connections {
        target: WallpaperService

        function onVisualizerChanged(): void {
            Qt.callLater(() => {
                root.visualizerEnabled = WallpaperService.visualizer;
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
