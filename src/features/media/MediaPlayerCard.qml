pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import QtQuick.Window
import Quickshell.Widgets
import qs.src.design.components
import qs.src.services.network
import qs.src.services.power
import qs.src.design

// Android 16 (Material 3 Expressive) system media player card.
//
// The 909x441 reference frame is scaled by `u`; radii, strokes and offsets
// are design values multiplied by `u`, so the card keeps the reference
// proportions at any width. Text uses fixed point sizes for legibility. The
// actual height is cropped slightly below the frame so the visible padding
// matches on all four sides.
Item {
    id: root

    property string title: ""
    property string artist: ""
    property string artworkUrl: ""
    property string trackKey: ""
    property string appIconSource: ""
    // Material You roles extracted from the artwork; the fallbacks keep the
    // card themed before extraction finishes or when there is no artwork.
    property var paletteColors: ({})
    property bool playing: false
    property bool canGoNext: false
    property bool canGoPrevious: false
    property bool canSeek: false
    property real position: 0
    // Optional on-demand position source. The panel recreates or reopens the
    // card between sparse MPRIS updates, so the card must be able to ask for
    // the current estimate rather than trusting a stale binding value.
    property var positionProvider: null
    property real duration: 0
    // Host can freeze the wave animation while the card is off-screen.
    property bool animationActive: true
    // Power saver drops decorative cross-fades and colour sweeps.
    readonly property bool motionEnabled: !PowerService.powerSaver && !Motion.reducedMotion
    // The shared Motion spring is tuned for the bar's subtle 4% press scale.
    // The card's buttons move further, so the same low damping reads as several
    // visible wobbles; use a little more damping for a single bounce.
    readonly property real buttonSpringDamping: 0.26

    signal playPauseRequested
    signal nextRequested
    signal previousRequested
    signal seekRequested(real seconds)

    // Cropping the 441u frame to 422u leaves the same 36u visible padding on
    // every side: the icon starts at 36u and the thumb bottom sits 36u above
    // the card edge.
    readonly property real designWidth: 909
    readonly property real cardHeight: 422
    readonly property real u: root.width / root.designWidth

    implicitWidth: root.designWidth
    implicitHeight: root.cardHeight * root.u

    readonly property color cardFallback: "#1a1815"
    property color onArtwork: root.paletteColors.onSurface || "#f5f1e9"
    property color onArtworkMuted: root.paletteColors.onSurfaceVariant || "#a8a39b"
    property color lightContainer: root.paletteColors.primary || "#e7e2d9"
    property color lightContent: root.paletteColors.onPrimary || "#1d1b18"
    property color scrimColor: root.paletteColors.surface || "#1a1815"

    // Palette changes arrive with each new track; fade between the roles
    // instead of snapping every widget to the new colors at once.
    Behavior on onArtwork {
        enabled: root.motionEnabled

        ColorAnimation {
            duration: Motion.durationExpressiveSlowEffects
            easing.type: Motion.easingStandard
            easing.bezierCurve: Motion.standardCurve
        }
    }
    Behavior on onArtworkMuted {
        enabled: root.motionEnabled

        ColorAnimation {
            duration: Motion.durationExpressiveSlowEffects
            easing.type: Motion.easingStandard
            easing.bezierCurve: Motion.standardCurve
        }
    }
    Behavior on lightContainer {
        enabled: root.motionEnabled

        ColorAnimation {
            duration: Motion.durationExpressiveSlowEffects
            easing.type: Motion.easingStandard
            easing.bezierCurve: Motion.standardCurve
        }
    }
    Behavior on lightContent {
        enabled: root.motionEnabled

        ColorAnimation {
            duration: Motion.durationExpressiveSlowEffects
            easing.type: Motion.easingStandard
            easing.bezierCurve: Motion.standardCurve
        }
    }
    Behavior on scrimColor {
        enabled: root.motionEnabled

        ColorAnimation {
            duration: Motion.durationExpressiveSlowEffects
            easing.type: Motion.easingStandard
            easing.bezierCurve: Motion.standardCurve
        }
    }
    readonly property real appIconPadding: 7 * root.u

    readonly property real inset: 36 * root.u
    readonly property real cornerRadius: 56 * root.u
    readonly property real pillTop: 51 * root.u
    readonly property real pillHeight: 54 * root.u
    readonly property real pillPadding: 25 * root.u
    readonly property real pillGap: 9 * root.u
    readonly property real pillFontSize: 24 * root.u
    readonly property real titleTop: 182 * root.u
    readonly property real titleFontSize: 15
    readonly property real artistTop: 233 * root.u
    readonly property real artistFontSize: 14
    readonly property real buttonSize: 112 * root.u
    readonly property real buttonTop: 160 * root.u
    readonly property real buttonRadius: 34 * root.u
    readonly property real transportSize: 62 * root.u
    readonly property real transportHitSize: 70 * root.u
    readonly property real rowCenter: 366 * root.u
    readonly property real trackLeft: 158 * root.u
    readonly property real trackRight: 748 * root.u
    readonly property real trackThickness: 3.2 * root.u
    readonly property real waveAmplitude: 6.25 * root.u
    readonly property real wavePeriod: 65 * root.u
    readonly property real waveThickness: 4.5 * root.u
    readonly property real thumbWidth: 8 * root.u
    readonly property real thumbHeight: 40 * root.u
    readonly property real textWidth: Math.max(0, root.width - root.inset * 2 - root.buttonSize - 24 * root.u)

    // Position is interpolated locally between the (coarse) MPRIS updates so
    // the wave and the thumb glide instead of jumping once per second.
    property bool scrubbing: false
    property real shownPosition: 0
    readonly property bool windowVisible: !Window.window || Window.window.visible

    readonly property real trackWidth: root.trackRight - root.trackLeft
    readonly property real progressFraction: root.duration > 0
        ? Math.max(0, Math.min(1, root.shownPosition / root.duration))
        : 0
    readonly property real thumbCenterX: root.trackLeft + root.progressFraction * root.trackWidth

    readonly property real wavePeak: root.waveAmplitude * root.waveAmplitudeFactor
    readonly property bool waveFlat: root.wavePeak <= 0.01
    readonly property real playedLength: Math.max(0, root.thumbCenterX - root.trackLeft)

    // The M3 media seekbar flattens while paused and while scrubbing, and in
    // power-saver mode it stays flat, then grows back when conditions allow.
    property real waveAmplitudeFactor: root.displayPlaying && !root.scrubbing
        && !PowerService.powerSaver ? 1 : 0
    Behavior on waveAmplitudeFactor {
        enabled: root.motionEnabled
        NumberAnimation { duration: 600; easing.type: Easing.OutCubic }
    }

    // MPRIS answers playback commands asynchronously, which showed up as lag
    // between the click and the button morphing. Show the requested state
    // immediately and reconcile with the player once it answers.
    property bool displayPlaying: root.playing

    onPlayingChanged: {
        playbackReconcile.stop();
        root.displayPlaying = root.playing;
        root.syncPosition();
    }

    function togglePlayback(): void {
        root.displayPlaying = !root.displayPlaying;
        root.playPauseRequested();
        playbackReconcile.restart();
    }

    Timer {
        id: playbackReconcile
        interval: 1500
        repeat: false
        onTriggered: root.displayPlaying = root.playing
    }

    function scrubAt(pointerX: real): void {
        if (root.duration <= 0)
            return;

        const fraction = Math.max(0, Math.min(1, (pointerX - root.trackLeft) / root.trackWidth));
        root.shownPosition = fraction * root.duration;
    }

    function syncPosition(): void {
        if (root.scrubbing)
            return;

        const source = root.positionProvider ? root.positionProvider() : root.position;
        const position = Math.max(0, Number(source) || 0);
        root.shownPosition = root.duration > 0 ? Math.min(position, root.duration) : position;
    }

    // The local interpolation stops while the panel is hidden. On reopen the
    // card must jump to the current player position instead of resuming from
    // the position it froze at.
    onPositionChanged: root.syncPosition()
    onDurationChanged: {
        if (root.scrubbing)
            return;

        if (root.duration <= 0)
            root.shownPosition = 0;
        else
            root.syncPosition();
    }
    onAnimationActiveChanged: {
        if (root.animationActive)
            root.syncPosition();
    }
    onWindowVisibleChanged: {
        if (root.windowVisible)
            root.syncPosition();
    }
    Component.onCompleted: root.syncPosition()

    Timer {
        interval: 250
        repeat: true
        // No point interpolating under a hidden panel; the next MPRIS tick
        // re-syncs the position when the card becomes visible again.
        running: root.animationActive && root.windowVisible && root.playing
            && root.duration > 0 && !root.scrubbing
        onTriggered: root.shownPosition = Math.min(root.duration, root.shownPosition + interval / 1000)
    }

    // Rounded clip, otherwise the square `clip` of a Rectangle would leave
    // the artwork visible in the corners.
    ClippingRectangle {
        id: surface

        anchors.fill: parent
        radius: root.cornerRadius
        color: root.cardFallback

        // Without artwork the card falls back to a dark warm gradient.
        Rectangle {
            anchors.fill: parent
            visible: !artworkLayer.hasReadyImage

            gradient: Gradient {
                GradientStop { position: 0.0; color: "#2a2620" }
                GradientStop { position: 1.0; color: "#131110" }
            }
        }

        // Two artwork slots cross-fade: the outgoing image stays on screen
        // while the incoming one decodes, so a track change never flashes the
        // card background.
        Item {
            id: artworkLayer

            anchors.fill: parent

            property string url: root.artworkUrl
            property int activeSlot: -1
            property int incomingSlot: -1
            property bool ready: false
            property string appliedTrackKey: ""
            property string requestedUrl: ""
            property string retriedUrl: ""
            // Remote artwork can fail while the shell is offline. Remember the
            // failed URL so a connectivity change can reload it even though
            // MPRIS never publishes new metadata in that case.
            property string failedUrl: ""
            property int failureCount: 0

            readonly property bool hasReadyImage: artworkA.status === Image.Ready
                || artworkB.status === Image.Ready

            function imageFor(slot) {
                return slot === 0 ? artworkA : artworkB;
            }

            function setSource(value, forceReload) {
                const source = String(value || "");

                if (source.length === 0) {
                    artworkA.source = "";
                    artworkB.source = "";
                    artworkLayer.activeSlot = -1;
                    artworkLayer.incomingSlot = -1;
                    return;
                }

                const incoming = artworkLayer.activeSlot === 0 ? 1 : 0;
                artworkLayer.incomingSlot = incoming;
                const image = artworkLayer.imageFor(incoming);

                // Some players reuse one artwork path while the file content
                // changes between tracks. Re-assigning the same URL is a no-op
                // for Image, so clear it first to force a fresh decode.
                if (forceReload && String(image.source) === source)
                    image.source = "";

                image.source = source;

                if (image.status === Image.Ready)
                    artworkLayer.activate(incoming);
            }

            function activate(slot) {
                if (artworkLayer.incomingSlot !== slot)
                    return;

                artworkLayer.incomingSlot = -1;
                artworkLayer.activeSlot = slot;
                artworkLayer.failedUrl = "";
                artworkLayer.failureCount = 0;
                artworkRetryTimer.stop();
                artworkClearTimer.restart();
            }

            function reload(slot, source) {
                const image = artworkLayer.imageFor(slot);
                image.source = "";
                image.source = source;
            }

            // A decode can fail while the player is still writing its artwork
            // file (or on a transient network error). Retry local artwork once
            // immediately; remote artwork gets an immediate attempt and then a
            // backoff timer that survives until the connection returns.
            function retry(slot, source) {
                const value = String(source || "");
                if (artworkLayer.incomingSlot !== slot || value.length === 0)
                    return;
                // Ignore a failure for artwork that has already been replaced.
                if (value !== artworkLayer.requestedUrl)
                    return;

                if (artworkLayer.retriedUrl !== value) {
                    artworkLayer.retriedUrl = value;
                    artworkLayer.reload(slot, value);
                    return;
                }

                artworkLayer.failedUrl = value;
                if (!/^https?:\/\//i.test(value))
                    return;

                const exponent = Math.min(artworkLayer.failureCount, 6);
                artworkRetryTimer.interval = Math.min(60000, 2000 * Math.pow(2, exponent));
                artworkLayer.failureCount += 1;
                artworkRetryTimer.restart();
            }

            function retryNow(resetBackoff) {
                const source = String(artworkLayer.url || "");
                if (source.length === 0 || artworkLayer.failedUrl !== source)
                    return;
                if (!/^https?:\/\//i.test(source))
                    return;

                artworkRetryTimer.stop();
                if (resetBackoff === true)
                    artworkLayer.failureCount = 0;
                // Clear first so a second connectivity signal for the same
                // event does not start another load while this one decodes.
                artworkLayer.failedUrl = "";
                const slot = artworkLayer.incomingSlot >= 0
                    ? artworkLayer.incomingSlot
                    : (artworkLayer.activeSlot === 0 ? 1 : 0);
                artworkLayer.incomingSlot = slot;
                artworkLayer.reload(slot, source);
            }

            // A change to either the track key or the artwork URL means the
            // artwork changed. Both are watched because players publish them
            // in separate metadata updates, in either order; a URL rotation
            // for the same track simply refreshes identical pixels.
            function sync() {
                if (!artworkLayer.ready)
                    return;

                const source = String(url || "");
                const trackKey = String(root.trackKey || "");
                const trackChanged = trackKey !== artworkLayer.appliedTrackKey;

                if (source.length === 0) {
                    artworkLayer.appliedTrackKey = trackKey;
                    artworkLayer.requestedUrl = "";
                    artworkLayer.failedUrl = "";
                    artworkLayer.failureCount = 0;
                    artworkRetryTimer.stop();
                    artworkLayer.setSource("");
                    return;
                }

                if (!trackChanged && source === artworkLayer.requestedUrl)
                    return;

                artworkLayer.appliedTrackKey = trackKey;
                artworkLayer.requestedUrl = source;
                artworkLayer.retriedUrl = "";
                artworkLayer.failedUrl = "";
                artworkLayer.failureCount = 0;
                artworkRetryTimer.stop();
                // Reload the cover when the track changed even if the player
                // reports the same URL, since its file content may be new.
                artworkLayer.setSource(source, trackChanged);
            }

            function scheduleSync() {
                Qt.callLater(artworkLayer.sync);
            }

            onUrlChanged: artworkLayer.scheduleSync()
            Component.onCompleted: {
                artworkLayer.ready = true;
                artworkLayer.scheduleSync();
            }

            Connections {
                target: root

                function onTrackKeyChanged() {
                    artworkLayer.scheduleSync();
                }
            }

            Connections {
                target: NetworkService

                function onHasInternetChanged() {
                    if (NetworkService.hasInternet)
                        artworkLayer.retryNow(true);
                }

                function onConnectedChanged() {
                    if (NetworkService.connected)
                        artworkLayer.retryNow(true);
                }
            }

            Timer {
                id: artworkRetryTimer

                interval: 2000
                repeat: false
                onTriggered: artworkLayer.retryNow(false)
            }

            Image {
                id: artworkA

                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                visible: false
                // The artwork is only ever shown blurred, so a smaller decode
                // is indistinguishable and saves memory and upload bandwidth.
                sourceSize.width: 256
                sourceSize.height: 256

                onStatusChanged: {
                    if (status === Image.Ready) {
                        if (artworkLayer.incomingSlot === 0)
                            artworkLayer.activate(0);
                    } else if (status === Image.Error) {
                        artworkLayer.retry(0, source);
                    }
                }
            }

            // Android dims and blurs the artwork instead of covering it with
            // a flat scrim.
            MultiEffect {
                id: artworkEffectA

                anchors.fill: parent
                visible: artworkA.status === Image.Ready
                source: artworkA
                opacity: artworkLayer.activeSlot === 0 ? 1 : 0
                autoPaddingEnabled: false
                blurEnabled: true
                blur: 1.0
                blurMax: Math.max(1, Math.round(20 * root.u))
                saturation: -0.05
                brightness: 0.0

                // Cache the blurred artwork. It only changes when a track
                // changes, so the full-card blur no longer re-runs on every
                // frame while the wave animates. Half resolution is
                // unnoticeable under the blur and reduces fill by 4x.
                layer.enabled: artworkA.status === Image.Ready
                layer.smooth: true
                layer.textureSize: Qt.size(Math.max(1, Math.round(width / 2)),
                                           Math.max(1, Math.round(height / 2)))

                Behavior on opacity {
                    enabled: root.motionEnabled

                    NumberAnimation {
                        duration: 450
                        easing.type: Motion.easingStandard
                        easing.bezierCurve: Motion.standardCurve
                    }
                }
            }

            Image {
                id: artworkB

                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                visible: false
                sourceSize.width: 256
                sourceSize.height: 256

                onStatusChanged: {
                    if (status === Image.Ready) {
                        if (artworkLayer.incomingSlot === 1)
                            artworkLayer.activate(1);
                    } else if (status === Image.Error) {
                        artworkLayer.retry(1, source);
                    }
                }
            }

            MultiEffect {
                id: artworkEffectB

                anchors.fill: parent
                visible: artworkB.status === Image.Ready
                source: artworkB
                opacity: artworkLayer.activeSlot === 1 ? 1 : 0
                autoPaddingEnabled: false
                blurEnabled: true
                blur: 1.0
                blurMax: Math.max(1, Math.round(20 * root.u))
                saturation: -0.05
                brightness: 0.0

                // Same cached, half-resolution blur as artworkEffectA.
                layer.enabled: artworkB.status === Image.Ready
                layer.smooth: true
                layer.textureSize: Qt.size(Math.max(1, Math.round(width / 2)),
                                           Math.max(1, Math.round(height / 2)))

                Behavior on opacity {
                    enabled: root.motionEnabled

                    NumberAnimation {
                        duration: 450
                        easing.type: Motion.easingStandard
                        easing.bezierCurve: Motion.standardCurve
                    }
                }
            }

            Timer {
                id: artworkClearTimer

                interval: 520
                repeat: false
                onTriggered: {
                    if (artworkLayer.incomingSlot !== -1)
                        return;

                    if (artworkLayer.activeSlot !== 0)
                        artworkA.source = "";
                    if (artworkLayer.activeSlot !== 1)
                        artworkB.source = "";
                }
            }
        }

        // A light palette tint keeps the artwork colourful, then two
        // gradients darken only where text and controls sit: the title block
        // on the left and the transport row at the bottom. That keeps
        // onSurface/onSurfaceVariant readable even on bright artwork without
        // turning the whole card into a dark slab.
        Rectangle {
            anchors.fill: parent
            color: root.scrimColor
            opacity: 0.32
        }

        Rectangle {
            anchors.fill: parent

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop { position: 0.0; color: Qt.rgba(root.scrimColor.r, root.scrimColor.g, root.scrimColor.b, 0.66) }
                GradientStop { position: 0.58; color: Qt.rgba(root.scrimColor.r, root.scrimColor.g, root.scrimColor.b, 0.0) }
                GradientStop { position: 1.0; color: Qt.rgba(root.scrimColor.r, root.scrimColor.g, root.scrimColor.b, 0.0) }
            }
        }

        Rectangle {
            anchors.fill: parent

            gradient: Gradient {
                GradientStop { position: 0.55; color: Qt.rgba(root.scrimColor.r, root.scrimColor.g, root.scrimColor.b, 0.0) }
                GradientStop { position: 1.0; color: Qt.rgba(root.scrimColor.r, root.scrimColor.g, root.scrimColor.b, 0.55) }
            }
        }

        // Application icon of the player.
        Item {
            id: appIconSlot

            // The icon's left padding is not part of the content inset, so the
            // artwork itself lines up with the title.
            x: root.inset - root.appIconPadding
            y: 29 * root.u
            width: 78 * root.u
            height: width

            Image {
                anchors.fill: parent
                anchors.margins: root.appIconPadding
                visible: root.appIconSource.length > 0
                source: root.appIconSource
                fillMode: Image.PreserveAspectFit
                sourceSize.width: Math.round(width)
                sourceSize.height: Math.round(height)
                asynchronous: true
                smooth: true
            }

            M3Icon {
                anchors.centerIn: parent
                visible: root.appIconSource.length === 0
                name: "music_note"
                size: Math.round(54 * root.u)
                filled: true
                color: root.onArtwork
            }
        }

        /* Output switcher pill, disabled until output switching exists.
        // Output device pill ("This phone").
        Rectangle {
            id: outputPill

            anchors.right: parent.right
            anchors.rightMargin: 48 * root.u
            y: root.pillTop
            width: pillContent.implicitWidth + root.pillPadding * 2
            height: root.pillHeight
            radius: height / 2
            color: root.lightContainer

            Row {
                id: pillContent

                anchors.centerIn: parent
                spacing: root.pillGap

                M3Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "smartphone"
                    size: Math.round(29 * root.u)
                    color: root.lightContent
                }

                M3Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("This phone")
                    color: root.lightContent
                    font.pixelSize: root.pillFontSize
                    font.weight: Font.Medium
                    textFormat: Text.PlainText
                }
            }
        }
        */

        M3Text {
            id: titleText

            x: root.inset
            y: root.titleTop
            width: root.textWidth
            text: root.title
            color: root.onArtwork
            font.pixelSize: root.titleFontSize
            font.weight: Font.Medium
            elide: Text.ElideRight
            maximumLineCount: 1
            textFormat: Text.PlainText
        }

        M3Text {
            id: artistText

            x: root.inset
            y: root.artistTop
            width: root.textWidth
            text: root.artist
            color: root.onArtworkMuted
            font.pixelSize: root.artistFontSize
            font.weight: Font.Normal
            elide: Text.ElideRight
            maximumLineCount: 1
            textFormat: Text.PlainText
        }

        // Expressive play/pause button.
        Rectangle {
            id: playButton

            z: 2
            x: parent.width - root.inset - width
            y: root.buttonTop
            width: root.buttonSize
            height: width
            // Playing: rounded square. Paused: circle. Only the shape morphs;
            // the icon still swaps as before.
            radius: root.displayPlaying ? root.buttonRadius : width / 2
            color: root.lightContainer
            scale: playMouse.pressed ? 0.9 : 1

            Behavior on scale {
                enabled: !Motion.reducedMotion

                SpringAnimation {
                    spring: Motion.fastSpatialSpring
                    damping: root.buttonSpringDamping
                    mass: Motion.fastSpatialMass
                    epsilon: Motion.fastSpatialEpsilon
                }
            }

            Behavior on radius {
                enabled: root.motionEnabled

                NumberAnimation {
                    duration: Motion.durationExpressiveFastSpatial
                    easing.type: Motion.easingExpressiveSpatial
                    easing.bezierCurve: Motion.expressiveFastSpatialCurve
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: root.lightContent
                opacity: playMouse.pressed ? 0.1 : playMouse.containsMouse ? 0.06 : 0

                Behavior on opacity {
                    enabled: !Motion.reducedMotion
                    NumberAnimation { duration: 100 }
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: 13 * root.u
                visible: root.displayPlaying

                Rectangle {
                    width: 13 * root.u
                    height: 46 * root.u
                    radius: 5 * root.u
                    color: root.lightContent
                }

                Rectangle {
                    width: 13 * root.u
                    height: 46 * root.u
                    radius: 5 * root.u
                    color: root.lightContent
                }
            }

            Shape {
                anchors.centerIn: parent
                width: 34 * root.u
                height: 40 * root.u
                visible: !root.displayPlaying

                ShapePath {
                    fillColor: root.lightContent
                    strokeColor: root.lightContent
                    strokeWidth: 5 * root.u
                    joinStyle: ShapePath.RoundJoin
                    capStyle: ShapePath.RoundCap

                    PathPolyline {
                        path: [
                            Qt.point(3 * root.u, 3 * root.u),
                            Qt.point(3 * root.u, 37 * root.u),
                            Qt.point(31 * root.u, 20 * root.u),
                            Qt.point(3 * root.u, 3 * root.u)
                        ]
                    }
                }
            }

            MouseArea {
                id: playMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.togglePlayback()
            }
        }

        component TransportButton: Item {
            id: transport

            property string iconName
            property bool active: true

            signal clicked

            width: root.transportHitSize
            height: root.transportHitSize
            scale: transportMouse.pressed && transport.active ? 0.9 : 1

            Behavior on scale {
                enabled: !Motion.reducedMotion

                SpringAnimation {
                    spring: Motion.fastSpatialSpring
                    damping: root.buttonSpringDamping
                    mass: Motion.fastSpatialMass
                    epsilon: Motion.fastSpatialEpsilon
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: root.transportHitSize - 4 * root.u
                height: width
                radius: width / 2
                color: root.onArtwork
                opacity: transportMouse.pressed ? 0.12 : transportMouse.containsMouse ? 0.07 : 0

                Behavior on opacity {
                    enabled: !Motion.reducedMotion
                    NumberAnimation { duration: 100 }
                }
            }

            M3Icon {
                anchors.centerIn: parent
                name: transport.iconName
                size: Math.round(root.transportSize)
                filled: false
                color: root.onArtwork
                opacity: transport.active ? 1 : 0.38
            }

            MouseArea {
                id: transportMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: transport.clicked()
            }
        }

        TransportButton {
            x: root.inset - (width - root.transportSize) / 2
            y: root.rowCenter - height / 2
            iconName: "skip_previous"
            active: root.canGoPrevious
            onClicked: root.previousRequested()
        }

        TransportButton {
            x: root.width - root.inset - width + (width - root.transportSize) / 2
            y: root.rowCenter - height / 2
            iconName: "skip_next"
            active: root.canGoNext
            onClicked: root.nextRequested()
        }

        // Played portion: the M3 Expressive wavy indicator.
        //
        // The whole wave is evaluated in one fragment shader. There are no
        // path strings, no re-tessellation and no per-frame JavaScript: a tiny
        // timer tick advances one phase uniform, and the GPU rasterizes a quad
        // exactly as wide as the played portion.
        ShaderEffect {
            id: waveEffect

            x: root.trackLeft - root.waveThickness / 2
            y: root.rowCenter - height / 2
            width: root.playedLength + root.waveThickness / 2
            // Fixed to the maximum wave height so the flatten-on-pause
            // animation never resizes or reallocates the effect.
            height: root.waveAmplitude * 2 + root.waveThickness + 2
            visible: root.playedLength > 0 && !root.waveFlat

            property vector2d itemSize: Qt.vector2d(width, height)
            property real head: root.playedLength
            property real phase: 0
            property real amplitude: root.wavePeak
            property real wavelength: root.wavePeriod
            property real thickness: root.waveThickness
            property real leftPad: root.waveThickness / 2
            property real dpr: Screen.devicePixelRatio
            property color waveColor: root.onArtwork

            fragmentShader: "shaders/wavy_progress.frag.qsb"

            // A 17 ms timer caps the wave at ~59 fps, so high-refresh displays
            // do not pay for 120/144 Hz updates. One float per tick, no path
            // work. It stops by itself once the wave has flattened, including
            // when power saver turns the track into a straight line.
            Timer {
                interval: 17
                repeat: true
                running: root.visible
                    && root.animationActive
                    && root.playedLength > 0
                    && root.displayPlaying
                    && !root.scrubbing
                    && !root.waveFlat
                    && root.windowVisible
                onTriggered: waveEffect.phase = (waveEffect.phase + interval / 1000 * Math.PI * 2) % (Math.PI * 2)
            }
        }

        // When flattened, a plain rectangle replaces the shader so a paused
        // card costs zero fragment-shader work even if the window repaints.
        Rectangle {
            x: root.trackLeft
            y: root.rowCenter - height / 2
            width: root.playedLength
            height: root.waveThickness
            radius: height / 2
            color: root.onArtwork
            visible: root.playedLength > 0 && root.waveFlat
        }

        // Remaining portion: a thin straight line.
        Rectangle {
            x: root.thumbCenterX
            y: root.rowCenter - height / 2
            width: Math.max(0, root.trackRight - x)
            height: root.trackThickness
            radius: height / 2
            color: root.onArtwork
            opacity: 0.42
        }

        Rectangle {
            id: thumb

            x: root.thumbCenterX - width / 2
            y: root.rowCenter - height / 2
            width: root.scrubbing ? root.thumbWidth * 1.35 : root.thumbWidth
            height: root.scrubbing ? root.thumbHeight * 1.2 : root.thumbHeight
            radius: width / 2
            color: root.onArtwork

            Behavior on width {
                enabled: !Motion.reducedMotion
                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
            }
            Behavior on height {
                enabled: !Motion.reducedMotion
                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
            }
        }

        MouseArea {
            id: seekArea

            x: root.trackLeft - 14 * root.u
            y: root.rowCenter - 30 * root.u
            width: root.trackWidth + 28 * root.u
            height: 60 * root.u
            visible: root.canSeek
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onPressed: mouse => {
                root.scrubbing = true;
                root.scrubAt(seekArea.x + mouse.x);
            }
            onPositionChanged: mouse => {
                if (root.scrubbing)
                    root.scrubAt(seekArea.x + mouse.x);
            }
            onReleased: {
                if (!root.scrubbing)
                    return;

                root.scrubbing = false;
                root.seekRequested(root.shownPosition);
            }
            onCanceled: root.scrubbing = false
        }
    }
}
