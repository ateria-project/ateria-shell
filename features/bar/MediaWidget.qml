import QtQuick
import Quickshell.Widgets
import qs.components
import qs.platform.media
import qs.platform.network
import qs.platform.power
import qs.theme

Rectangle {
    id: root

    readonly property bool hovered: mediaHoverHandler.hovered
    readonly property int maximumWidth: 260
    readonly property int artworkSize: 22
    readonly property int playPauseButtonWidth: 28
    readonly property int nextButtonWidth: 24
    readonly property int leftContentMargin: 3
    readonly property int rightContentMargin: 2
    readonly property real marqueeVelocity: 60
    readonly property real fixedContentWidth: root.leftContentMargin + root.rightContentMargin + root.artworkSize + root.playPauseButtonWidth + root.nextButtonWidth + Metrics.spacingXs + Metrics.spacingSm * 2
    readonly property real maximumTextWidth: root.maximumWidth - root.fixedContentWidth
    readonly property real fittedTextWidth: Math.min(titleText.implicitWidth, root.maximumTextWidth)
    readonly property bool playing: MprisService.isPlaying
    // MPRIS answers playback commands asynchronously, which made the bar icon
    // lag behind the click. Show the requested state immediately and reconcile
    // with the player once it answers.
    property bool displayPlaying: root.playing
    readonly property real position: MprisService.position
    readonly property real length: MprisService.length
    property real shownPosition: 0
    readonly property real progressFraction: root.length > 0
        ? Math.max(0, Math.min(1, root.shownPosition / root.length))
        : 0
    readonly property bool activeArtworkReady: {
        const active = root.activeArtworkSlot === 0 ? artworkA : artworkB;
        return active.status === Image.Ready && active.source.toString().length > 0;
    }

    property bool inactiveHidden: false
    property int activeArtworkSlot: 0
    property int pendingArtworkSlot: -1
    property string requestedArtworkUrl: ""
    property bool artworkInitialized: false
    property string artworkTrackKey: ""
    property string pendingArtworkRotationKey: ""
    property string rotatedArtworkKey: ""
    property bool initialMarqueeActive: false
    // Keep the failed remote URL so the widget can reload it when the network
    // returns without waiting for MPRIS to publish a new track.
    property string failedArtworkUrl: ""
    property string retriedArtworkUrl: ""
    property int artworkFailureCount: 0

    readonly property bool isActive: MprisService.available && (!MediaSettings.hideWhenInactive || !root.inactiveHidden)
    readonly property real activeImplicitWidth: root.fixedContentWidth + root.fittedTextWidth

    function updateInactivityState() {
        if (!MediaSettings.hideWhenInactive || !MprisService.available) {
            inactivityTimer.stop();
            root.inactiveHidden = false;
            return;
        }
        if (root.playing) {
            inactivityTimer.stop();
            root.inactiveHidden = false;
            return;
        }
        root.inactiveHidden = false;
        inactivityTimer.restart();
    }

    function syncPosition() {
        const position = Math.max(0, MprisService.position);
        root.shownPosition = root.length > 0 ? Math.min(position, root.length) : position;
    }

    function togglePlayback(): void {
        root.displayPlaying = !root.displayPlaying;
        MprisService.togglePlayback();
        playbackReconcile.restart();
    }

    function syncArtwork() {
        const trackKey = MprisService.trackKey;
        const source = MprisService.artworkUrl;

        if (trackKey === root.artworkTrackKey && source === root.requestedArtworkUrl)
            return;

        const trackChanged = trackKey !== root.artworkTrackKey;
        root.artworkTrackKey = trackKey;
        root.failedArtworkUrl = "";
        root.retriedArtworkUrl = "";
        root.artworkFailureCount = 0;
        artworkRetryTimer.stop();
        // Reload the cover when the track changed even if the player reports
        // the same URL, since its file content may be new.
        root.updateArtwork(source, trackChanged);
    }

    function artworkLoaded(slot: int) {
        if (root.pendingArtworkSlot === slot)
            root.activatePendingArtwork();

        if (root.activeArtworkSlot !== slot)
            return;

        root.failedArtworkUrl = "";
        root.retriedArtworkUrl = "";
        root.artworkFailureCount = 0;
        artworkRetryTimer.stop();
    }

    function artworkFailed(slot: int, source: string) {
        const value = String(source || "");
        if (root.pendingArtworkSlot === slot)
            root.activatePendingArtwork();

        // Ignore an old slot finishing after the current artwork changed.
        if (root.activeArtworkSlot !== slot || value !== root.requestedArtworkUrl)
            return;

        // Local files can fail while the player is still writing them. Retry
        // those once immediately; remote artwork uses the shared backoff so it
        // also recovers after the shell starts without a connection.
        const remote = /^https?:\/\//i.test(value);
        if (!remote) {
            if (root.retriedArtworkUrl !== value) {
                root.retriedArtworkUrl = value;
                root.updateArtwork(value, true);
            }
            return;
        }

        root.failedArtworkUrl = value;
        const exponent = Math.min(root.artworkFailureCount, 6);
        artworkRetryTimer.interval = Math.min(60000, 2000 * Math.pow(2, exponent));
        root.artworkFailureCount += 1;
        artworkRetryTimer.restart();
    }

    function retryArtworkNow(resetBackoff: bool) {
        const source = String(MprisService.artworkUrl || "");
        if (source.length === 0 || root.failedArtworkUrl !== source)
            return;
        if (!/^https?:\/\//i.test(source))
            return;

        artworkRetryTimer.stop();
        if (resetBackoff)
            root.artworkFailureCount = 0;
        // Clear first so a second connectivity signal for the same event does
        // not start another load while this one is still decoding.
        root.failedArtworkUrl = "";
        root.updateArtwork(source, true);
    }

    function updateArtwork(source: string, forceReload: bool) {
        if (root.artworkInitialized && source === root.requestedArtworkUrl && !forceReload)
            return;

        root.requestedArtworkUrl = source;

        if (!root.artworkInitialized) {
            artworkA.source = source;
            root.activeArtworkSlot = 0;
            root.pendingArtworkSlot = -1;
            root.artworkInitialized = true;
            return;
        }

        const incomingSlot = root.activeArtworkSlot === 0 ? 1 : 0;
        const incoming = incomingSlot === 0 ? artworkA : artworkB;
        // Some players reuse one artwork path between tracks; re-assigning the
        // same URL does not reload the image, so clear it first.
        if (forceReload && incoming.source.toString() === source)
            incoming.source = "";
        incoming.source = source;
        root.pendingArtworkSlot = incomingSlot;

        if (source.length === 0 || incoming.status === Image.Ready || incoming.status === Image.Error)
            root.activatePendingArtwork();
    }

    function activatePendingArtwork() {
        if (root.pendingArtworkSlot < 0)
            return;

        const previous = root.activeArtworkSlot === 0 ? artworkA : artworkB;
        root.activeArtworkSlot = root.pendingArtworkSlot;
        root.pendingArtworkSlot = -1;
        previous.source = "";
    }

    function scheduleArtworkRotation() {
        root.pendingArtworkRotationKey = [
            MprisService.identity,
            MprisService.displayText,
            MprisService.trackKey
        ].join("\u001f");

        // MPRIS metadata properties commonly change together. Wait until the
        // current event-loop turn is complete so they produce one rotation.
        Qt.callLater(root.startArtworkRotation);
    }

    function startArtworkRotation() {
        if (Motion.reducedMotion) {
            artworkRotation.stop();
            artworkClip.rotation = 0;
            return;
        }

        const key = root.pendingArtworkRotationKey;
        if (key.length === 0 || key === root.rotatedArtworkKey || !root.isActive || !root.activeArtworkReady || PowerService.powerSaver)
            return;

        root.rotatedArtworkKey = key;
        artworkRotation.restart();
    }

    function stopMarquee() {
        marqueeAnimation.stop();
        marqueeReturn.stop();
    }

    function scheduleMarqueeSync() {
        // Text and implicitWidth commonly change in the same event-loop turn.
        // Coalesce those notifications so the marquee is configured once using
        // the final geometry instead of repeatedly stopping and restarting.
        Qt.callLater(root.syncMarquee);
    }

    function syncMarquee() {
        if (mediaWidthAnimation.running)
            return;

        if (root.initialMarqueeActive)
            root.startMarquee(true);
        else
            root.updateMarquee();
    }

    function updateMarquee() {
        if (Motion.reducedMotion) {
            root.stopMarquee();
            root.initialMarqueeActive = false;
            titleText.x = 0;
            return;
        }

        if (root.initialMarqueeActive)
            return;

        if (root.hovered && titleViewport.overflowDistance > 0) {
            // Preserve the current x when reversing a return animation.
            root.startMarquee(false);
            return;
        }

        marqueeAnimation.stop();
        if (Math.abs(titleText.x) < 0.5) {
            titleText.x = 0;
            return;
        }

        marqueeReturn.from = titleText.x;
        marqueeReturn.to = 0;
        marqueeReturn.duration = Math.max(1, Math.round(Math.abs(titleText.x) / root.marqueeVelocity * 1000));
        marqueeReturn.restart();
    }

    function requestInitialMarquee() {
        root.stopMarquee();
        root.initialMarqueeActive = titleText.text.length > 0;
        titleText.x = 0;
        root.scheduleMarqueeSync();
    }

    function startMarquee(resetPosition: bool) {
        if (Motion.reducedMotion) {
            root.stopMarquee();
            root.initialMarqueeActive = false;
            titleText.x = 0;
            return;
        }

        if (mediaWidthAnimation.running)
            return;

        root.stopMarquee();
        if (resetPosition)
            titleText.x = 0;

        const overflow = titleViewport.overflowDistance;
        if (overflow <= 0) {
            titleText.x = 0;
            root.initialMarqueeActive = false;
            return;
        }

        // The first leg may begin midway through the viewport when hover
        // reverses an in-progress return. Keep the same nominal velocity.
        const distanceToEnd = Math.abs(titleText.x + overflow);
        marqueeToEnd.duration = Math.max(1, Math.round(distanceToEnd / root.marqueeVelocity * 1000));
        marqueeToStart.duration = Math.max(1, Math.round(overflow / root.marqueeVelocity * 1000));
        marqueeAnimation.loops = root.initialMarqueeActive ? 1 : Animation.Infinite;
        marqueeAnimation.restart();
    }

    visible: root.isActive || root.implicitWidth > 0
    implicitWidth: root.isActive ? root.activeImplicitWidth : 0
    implicitHeight: 28
    radius: Metrics.radiusFull
    color: Theme.pillRest
    opacity: 1
    clip: true

    onPlayingChanged: {
        playbackReconcile.stop();
        root.displayPlaying = root.playing;
        root.updateInactivityState();
    }
    onDisplayPlayingChanged: {
        if (!Motion.reducedMotion)
            playPauseIconBounce.restart();
    }
    onPositionChanged: root.syncPosition()
    onLengthChanged: root.syncPosition()
    onIsActiveChanged: root.startArtworkRotation()
    onActiveArtworkReadyChanged: root.startArtworkRotation()
    onHoveredChanged: root.updateMarquee()
    Component.onCompleted: {
        root.updateInactivityState();
        root.artworkTrackKey = MprisService.trackKey;
        root.syncArtwork();
        root.syncPosition();
        root.scheduleArtworkRotation();
        root.requestInitialMarquee();
    }

    Connections {
        target: MprisService

        function onArtworkUrlChanged() {
            root.syncArtwork();
            root.scheduleArtworkRotation();
        }

        function onTrackKeyChanged() {
            root.syncArtwork();
            root.scheduleArtworkRotation();
        }

        function onDisplayTextChanged() {
            root.scheduleArtworkRotation();
        }

        function onAvailableChanged() {
            root.updateInactivityState();
            root.syncArtwork();
            root.syncPosition();
        }
    }

    Connections {
        target: NetworkService

        function onHasInternetChanged() {
            if (NetworkService.hasInternet)
                root.retryArtworkNow(true);
        }

        function onConnectedChanged() {
            if (NetworkService.connected)
                root.retryArtworkNow(true);
        }
    }

    Timer {
        id: artworkRetryTimer

        interval: 2000
        repeat: false
        onTriggered: root.retryArtworkNow(false)
    }

    Behavior on implicitWidth {
        NumberAnimation {
            id: mediaWidthAnimation

            duration: Motion.durationSpatialDefault
            easing.type: Motion.easingExpressiveSpatial
            easing.bezierCurve: Motion.expressiveDefaultSpatialCurve
            onRunningChanged: {
                if (running) {
                    root.stopMarquee();
                    titleText.x = 0;
                } else {
                    root.syncMarquee();
                }
            }
        }
    }

    Timer {
        id: inactivityTimer

        interval: MediaSettings.inactiveTimeout * 1000
        repeat: false
        onTriggered: root.inactiveHidden = true
    }

    Timer {
        id: playbackReconcile

        interval: 1500
        repeat: false
        onTriggered: root.displayPlaying = root.playing
    }

    // Pair the button press bounce with a small pop on the glyph itself so the
    // play/pause swap feels like part of the same response.
    NumberAnimation {
        id: playPauseIconBounce

        target: playPauseButton.contentItem
        property: "scale"
        from: 0.7
        to: 1
        duration: Motion.scaledDuration(260)
        easing.type: Easing.OutBack
    }

    // Advance the ring locally between MPRIS position updates. Quickshell
    // deliberately does not emit position changes every second, so reading
    // the property on a timer returns a stale value. A one-second step is
    // subpixel at this size; power saver halves the wakeups.
    Timer {
        interval: PowerService.powerSaver ? 2000 : 1000
        repeat: true
        running: root.isActive && root.displayPlaying && root.length > 0 && root.shownPosition < root.length
        onTriggered: root.shownPosition = Math.min(root.length, root.shownPosition + interval / 1000)
    }

    Connections {
        target: MediaSettings

        function onHideWhenInactiveChanged() {
            root.updateInactivityState();
        }

        function onInactiveTimeoutChanged() {
            root.updateInactivityState();
        }
    }

    Connections {
        target: PowerService

        function onPowerSaverChanged() {
            if (PowerService.powerSaver) {
                artworkRotation.stop();
                artworkClip.rotation = 0;
                root.rotatedArtworkKey = "";
            } else {
                root.startArtworkRotation();
            }
        }
    }

    Connections {
        target: Motion

        function onReducedMotionChanged() {
            if (Motion.reducedMotion) {
                root.stopMarquee();
                root.initialMarqueeActive = false;
                titleText.x = 0;
                artworkRotation.stop();
                artworkClip.rotation = 0;
                root.rotatedArtworkKey = "";
            } else {
                root.requestInitialMarquee();
                root.startArtworkRotation();
            }
        }
    }

    HoverHandler {
        id: mediaHoverHandler
    }

    ClippingRectangle {
        id: artworkClip

        anchors.left: parent.left
        anchors.leftMargin: root.leftContentMargin
        anchors.verticalCenter: parent.verticalCenter
        width: root.artworkSize
        height: root.artworkSize
        radius: Metrics.radiusFull
        color: Theme.fieldSurface
        border.width: 1
        border.color: Theme.scheme.outlineVariant
        contentUnderBorder: true
        transformOrigin: Item.Center

        // Cache the final clipped result. Rotation then transforms the tiny
        // cached texture instead of invalidating the clipping contents.
        layer.enabled: true
        layer.smooth: true

        Item {
            id: artworkRecord

            anchors.fill: parent

            M3Icon {
                anchors.centerIn: parent
                visible: !root.activeArtworkReady
                name: "music_note"
                size: 16
                filled: true
                color: Theme.scheme.onSurfaceVariant
            }

            Image {
                id: artworkA

                anchors.fill: parent
                visible: root.activeArtworkSlot === 0 && status === Image.Ready
                sourceSize.width: root.artworkSize * 2
                sourceSize.height: root.artworkSize * 2
                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectCrop
                onStatusChanged: {
                    if (status === Image.Ready)
                        root.artworkLoaded(0);
                    else if (status === Image.Error)
                        root.artworkFailed(0, source);
                }
            }

            Image {
                id: artworkB

                anchors.fill: parent
                visible: root.activeArtworkSlot === 1 && status === Image.Ready
                sourceSize.width: root.artworkSize * 2
                sourceSize.height: root.artworkSize * 2
                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectCrop
                onStatusChanged: {
                    if (status === Image.Ready)
                        root.artworkLoaded(1);
                    else if (status === Image.Error)
                        root.artworkFailed(1, source);
                }
            }
        }
    }

    // Compact determinate ring around the artwork.
    M3ProgressRing {
        anchors.centerIn: artworkClip
        width: 28
        height: 28
        indicatorSize: 28
        indicatorInset: 2
        trackThickness: 2.5
        indicatorTrackGapSize: 0
        progress: root.progressFraction
        visible: root.isActive && root.length > 0
    }

    M3Button {
        id: nextButton

        anchors.right: parent.right
        anchors.rightMargin: root.rightContentMargin
        anchors.verticalCenter: parent.verticalCenter
        width: root.nextButtonWidth
        height: 24
        enabled: MprisService.canGoNext
        style: M3Button.Text
        iconName: "skip_next"
        iconSize: 18
        iconFilled: true
        pressScale: 0.9
        pressDamping: 0.26
        contentColor: Theme.scheme.onSurface
        leftPadding: 3
        rightPadding: 5
        topPadding: 3
        bottomPadding: 3
        Accessible.name: qsTr("Next track")
        onClicked: MprisService.nextTrack()
    }

    M3Button {
        id: playPauseButton

        anchors.right: nextButton.left
        anchors.rightMargin: Metrics.spacingXs
        anchors.verticalCenter: parent.verticalCenter
        width: root.playPauseButtonWidth
        height: 24
        enabled: MprisService.canTogglePlayback
        style: M3Button.Tonal
        iconName: root.displayPlaying ? "pause" : "play_arrow"
        iconSize: 18
        iconFilled: true
        pressScale: 0.9
        pressDamping: 0.26
        leftPadding: 5
        rightPadding: 5
        topPadding: 3
        bottomPadding: 3
        Accessible.name: root.displayPlaying ? qsTr("Pause") : qsTr("Play")
        onClicked: root.togglePlayback()
    }

    Item {
        id: titleViewport

        readonly property real overflowDistance: Math.max(0, titleText.implicitWidth - titleViewport.width)

        anchors.left: artworkClip.right
        anchors.leftMargin: Metrics.spacingSm
        anchors.right: playPauseButton.left
        anchors.rightMargin: Metrics.spacingSm
        anchors.verticalCenter: parent.verticalCenter
        height: titleText.implicitHeight
        clip: true

        M3Text {
            id: titleText

            x: 0
            anchors.verticalCenter: parent.verticalCenter
            width: implicitWidth
            text: MprisService.displayText
            maximumLineCount: 1
            color: Theme.scheme.onSurface
            font.pixelSize: 12
            font.weight: Font.Medium
            onTextChanged: root.requestInitialMarquee()
            onImplicitWidthChanged: root.scheduleMarqueeSync()
        }
    }

    RotationAnimator {
        id: artworkRotation

        target: artworkClip
        from: 0
        to: 360
        duration: 12000
        loops: 1
        easing.type: Easing.Linear
    }

    SequentialAnimation {
        id: marqueeAnimation

        onFinished: {
            if (!root.initialMarqueeActive)
                return;

            root.initialMarqueeActive = false;
            root.updateMarquee();
        }

        NumberAnimation {
            id: marqueeToEnd

            target: titleText
            property: "x"
            to: -titleViewport.overflowDistance
            easing.type: Easing.InOutSine
        }
        PauseAnimation {
            duration: 1500
        }
        NumberAnimation {
            id: marqueeToStart

            target: titleText
            property: "x"
            to: 0
            easing.type: Easing.InOutSine
        }
        PauseAnimation {
            duration: root.initialMarqueeActive ? 0 : 1500
        }
    }

    NumberAnimation {
        id: marqueeReturn

        target: titleText
        property: "x"
        easing.type: Easing.InOutSine
    }
}
