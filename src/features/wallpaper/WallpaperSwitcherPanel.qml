pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell.Wayland
import qs.src.features.shared
import qs.src.design
import qs.src.design.components
import qs.src.services.wallpaper
import qs.src.services.workspace
import qs.src.services.bar
import qs.src.services.notifications
import qs.src.app
import "components"
import "WallpaperNaming.js" as Naming
import "WallpaperSwitcher.js" as Switcher

// Wallpaper switcher as a fanned card hand. The scroll position is kept in a
// scalar property and the cards are laid out around the middle from it, so the
// fan stays centred when the model reloads, the window resizes or a wallpaper
// is added. The scroll position is anchored to the focused file, not its rank.
TransientPanelWindow {
    id: root

    // Card and fan geometry.
    readonly property int cardWidth: Math.max(190,
        Math.min(232, Math.round(root.surfaceWidth * 0.115)))
    readonly property int cardHeight: Math.round(root.cardWidth * 1.5)
    readonly property int cardStride: Math.max(128, Math.round(root.cardWidth * 0.74))
    readonly property real fanStep: 6
    readonly property real fanRadius: root.cardStride
        / Math.sin(root.fanStep * Math.PI / 180)
    // Spacing curve for the horizontal spread: widest around the middle,
    // shrinking gently toward the ends so the outer cards tighten without
    // folding the hand back toward the centre.
    readonly property real fanSpacingFalloff: 0.06
    readonly property real fanMinimumSpacing: 0.45
    readonly property real visibleSlots: 6.4
    readonly property real fadeStart: 6.0
    readonly property int focusLift: 44
    readonly property int cardAreaHeight: root.cardHeight + root.cardBottomMargin
        + root.focusLift + 40
    readonly property int headerHeight: 96
    readonly property int railHeight: root.cardAreaHeight + root.headerHeight
    readonly property int cardBottomMargin: BarSettings.barAtBottom
        ? BarSettings.height + 10 : 20

    property int focusIndex: 0
    property int targetIndex: 0
    property string focusedFile: ""
    property int dragStartIndex: -1
    // Single source of truth for the hand's position. ListView only recycles
    // delegates; its own contentX/origin bookkeeping must never move the fan.
    property real scrollX: 0
    property real dragStartScroll: 0
    property string deleteTargetUrl: ""
    property string deleteTargetName: ""

    // A short pop on the card that was just applied. The hand stays open after
    // a pick, so the card needs to acknowledge the choice itself. The revision
    // is bumped on every pick and the matching delegate plays the animation.
    property int selectionPulseIndex: -1
    property int selectionPulseRevision: 0

    // Image decode failures are remembered outside delegates because ListView
    // delegates may be destroyed/reused while scrolling.
    property var failedWallpapers: ({})
    property bool lastCycleForward: true

    // 0 = hand hidden below the screen, 1 = fully fanned. Driven by the surface
    // transition rather than the generic slide helpers. `fanProgress` moves the
    // rail into place; `cardProgress` runs the per-card entrance/exit wave.
    property real fanProgress: 0
    property real cardProgress: 0
    property bool cardEntering: true
    property int transitionGeneration: -1

    // Per-card stagger. Each slot away from the middle waits a little longer,
    // but the wait grows with the square root of the distance, so the first
    // neighbour arrives with a beat and the rest of the hand accelerates after
    // it. Entrance and exit keep separate tuning: the slide up is a wider,
    // springier wave, while the retraction keeps its original softer curve so
    // the last cards to arrive are still the first to leave. Cards travel a
    // full card-area height so they start and finish completely below the
    // visible edge.
    readonly property real enterStaggerStep: 0.1
    readonly property real enterStaggerMaxDelay: 0.25
    readonly property real enterStaggerWindow: 0.45
    // Farther cards get a longer rise window: the slide up slows down as the
    // card leaves the middle of the hand. The delay cap is kept low so the
    // outer cards still have clock left to spend on their longer travel.
    readonly property real enterStaggerSpanStep: 0.06
    // Only the centred card gets a touch of spring on landing; its neighbours
    // use the plain ease-out.
    readonly property real enterStaggerSpring: 0.6
    readonly property real exitStaggerStep: 0.12
    readonly property real exitStaggerMaxDelay: 0.28
    readonly property real exitStaggerWindow: 0.62
    readonly property real cardTravelDistance: root.cardAreaHeight

    // The dim is independent of the rail so it can ease in and out on its own
    // gentle curve instead of snapping with the cards. On exit it lingers a
    // little after the hand has gone, which keeps the change from drawing
    // attention. `backdropStrength` lightens the peak shade slightly.
    property real backdropOpacity: 0
    readonly property real backdropStrength: 0.9

    // Wheel and touchpad scrolling is target based, like a browser: every
    // event pushes a target position ahead of the hand and the hand chases it
    // on a short exponential ease. A light push moves a little; a hard spin
    // leaves a long gap and moves fast. When input stops, the hand settles on
    // the nearest card so the fan always comes to rest well composed.
    property real scrollTarget: 0
    property bool wheelScrolling: false
    readonly property real wheelAnglePerNotch: 120
    readonly property real wheelNotchDistance: root.cardStride
    readonly property real wheelPixelGain: 1.15
    readonly property real wheelResponseTime: 0.07
    readonly property real wheelSnapTime: 0.11
    readonly property int wheelIdleDelay: 110
    readonly property real wheelSettleEpsilon: 0.35

    readonly property var wallpaperModel: WallpaperService.wallpapers
    readonly property int wallpaperCount: root.wallpaperModel.count
    readonly property int selectedIndex: {
        const selected = String(WallpaperService.selectedFile);
        // Scan the model instead of FolderListModel.indexOf(): indexOf can
        // disagree with get() while the folder is re-sorting after a delete.
        return selected.length > 0
            ? Switcher.indexOfFile(root.wallpaperModel, selected) : -1;
    }
    readonly property string focusedName: {
        if (root.wallpaperCount <= 0)
            return qsTr("WALLPAPER");
        const index = Math.max(0, Math.min(root.wallpaperCount - 1, root.focusIndex));
        const name = Naming.displayName(String(root.wallpaperModel.get(index, "fileName")));
        return name.length > 0 ? name.toUpperCase() : qsTr("WALLPAPER");
    }

    open: SurfaceController.wallpaperOpen
    targetScreen: SurfaceController.wallpaperScreen
    fallbackScreen: SurfaceController.preferredScreen(WorkspaceService.focusedOutputName)
    transitionsEnabled: true
    color: "transparent"

    WlrLayershell.exclusiveZone: 0
    WlrLayershell.keyboardFocus: root.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "ateria-shell-wallpaperswitcher"

    onTransitionRequested: (entering, generation) => root.runTransition(entering, generation)

    anchors {
        top: true
        right: true
        bottom: true
        left: true
    }

    function runTransition(entering, generation): void {
        root.transitionGeneration = generation;
        root.cardEntering = entering;
        fanAnimation.stop();
        cardAnimation.stop();
        backdropAnimation.stop();
        fanAnimation.from = root.fanProgress;
        fanAnimation.to = entering ? 1 : 0;
        cardAnimation.from = root.cardProgress;
        cardAnimation.to = fanAnimation.to;
        backdropAnimation.from = root.backdropOpacity;
        backdropAnimation.to = entering ? 1 : 0;

        if (Motion.reducedMotion) {
            root.fanProgress = fanAnimation.to;
            root.cardProgress = cardAnimation.to;
            root.backdropOpacity = backdropAnimation.to;
            root.completeTransition(generation);
            return;
        }

        const fanRemaining = Math.abs(fanAnimation.to - root.fanProgress);
        const cardRemaining = Math.abs(cardAnimation.to - root.cardProgress);
        const backdropRemaining = Math.abs(backdropAnimation.to
            - root.backdropOpacity);
        if (entering) {
            fanAnimation.duration = Math.max(1, Math.round(330 * fanRemaining));
            fanAnimation.easing.type = Motion.easingExpressiveSpatial;
            fanAnimation.easing.bezierCurve = Motion.expressiveDefaultSpatialCurve;
            // The card wave runs alongside the rail, with the per-card curve
            // owning the motion rather than the master clock.
            cardAnimation.duration = Math.max(1, Math.round(380 * cardRemaining));
            // A slow, symmetrical fade keeps the dim from arriving as a flash
            // behind the cards.
            backdropAnimation.duration = Math.max(1,
                Math.round(420 * backdropRemaining));
        } else {
            // The card wave is the entrance run backwards, a little quicker:
            // the same path, stagger and curve, so the hand retracts down the
            // way it came up but with less lingering. The rail clears faster
            // underneath it.
            fanAnimation.duration = Math.max(1, Math.round(200 * fanRemaining));
            fanAnimation.easing.type = Easing.InCubic;
            cardAnimation.duration = Math.max(1, Math.round(220 * cardRemaining));
            // Fade out slower than the cards so the backdrop is the last thing
            // to go, softly, rather than blinking away with the hand.
            backdropAnimation.duration = Math.max(1,
                Math.round(360 * backdropRemaining));
        }
        backdropAnimation.easing.type = Easing.InOutCubic;
        fanAnimation.start();
        cardAnimation.start();
        backdropAnimation.start();
    }

    function noteTransitionAnimationFinished(): void {
        // Keep the surface mounted until the rail, the card wave and the soft
        // backdrop fade have all finished; otherwise the dim would be cut off.
        if (fanAnimation.running || cardAnimation.running
                || backdropAnimation.running)
            return;
        root.completeTransition(root.transitionGeneration);
    }

    function closeSwitcher(): void {
        root.stopWheelScroll();
        SurfaceController.close("wallpaper");
    }

    // Apply a wallpaper but keep the hand on screen: selecting is browsing,
    // not leaving. The switcher only exits on Escape, a backdrop click or an
    // explicit close from the IPC.
    function selectWallpaper(url): void {
        const selectedUrl = String(url);
        if (selectedUrl.length === 0)
            return;

        WallpaperService.setSelectedFile(selectedUrl);
    }

    function requestDeleteFocused(): void {
        if (!root.open || root.wallpaperCount <= 0 || deleteDialog.opened)
            return;

        const index = Switcher.clampIndex(root.focusIndex, root.wallpaperCount);
        const url = String(root.wallpaperModel.get(index, "fileUrl"));
        if (url.length === 0)
            return;

        const fileName = String(root.wallpaperModel.get(index, "fileName"));
        const displayName = Naming.displayName(fileName);
        root.deleteTargetUrl = url;
        root.deleteTargetName = displayName.length > 0 ? displayName : fileName;
        deleteDialog.open();
    }

    function confirmDeleteFocused(): void {
        const source = root.deleteTargetUrl;
        if (source.length === 0)
            return;

        root.stopWheelScroll();
        scrollAnimation.stop();

        const count = root.wallpaperCount;
        const index = Switcher.indexOfFile(root.wallpaperModel, source);

        const replacement = Switcher.replacementIndexAfterDelete(index, count);
        const replacementUrl = index >= 0 && replacement >= 0 && replacement < count
            ? String(root.wallpaperModel.get(replacement, "fileUrl")) : "";

        if (!WallpaperService.deleteWallpaper(source)) {
            const detail = WallpaperService.lastError.length > 0
                ? WallpaperService.lastError : source;
            NotificationService.notify(qsTr("Could not delete wallpaper"),
                detail, "dialog-error");
            return;
        }

        // Keep the hand on the card that takes the deleted card's place while
        // the folder model drops the removed entry.
        root.focusedFile = replacementUrl;
        root.syncCurrentWallpaper();
        root.scheduleSyncCurrentWallpaper();
    }

    function isWallpaperFailed(url): bool {
        return root.failedWallpapers[String(url)] === true;
    }

    function markWallpaperFailed(url): void {
        const key = String(url);
        if (key.length === 0 || root.failedWallpapers[key] === true)
            return;

        // Reassign the object so QML bindings observing failedWallpapers are notified.
        const updated = {};
        for (const existingKey in root.failedWallpapers)
            updated[existingKey] = root.failedWallpapers[existingKey];
        updated[key] = true;
        root.failedWallpapers = updated;

        if (String(WallpaperService.selectedFile) === key)
            Qt.callLater(() => root.cycleWallpaper(root.lastCycleForward));
    }

    function cycleWallpaper(forward): void {
        const count = root.wallpaperCount;
        if (count <= 0)
            return;

        root.lastCycleForward = forward;

        const currentIndex = root.selectedIndex;
        let searchIndex = currentIndex < 0 ? (forward ? -1 : 0) : currentIndex;

        for (let steps = 0; steps < count; ++steps) {
            searchIndex = forward ? (searchIndex + 1) % count : (searchIndex - 1 + count) % count;

            const nextUrl = String(root.wallpaperModel.get(searchIndex, "fileUrl"));
            if (nextUrl.length === 0 || root.isWallpaperFailed(nextUrl)
                    || !WallpaperService.isSelectable(nextUrl))
                continue;

            WallpaperService.setSelectedFile(nextUrl);
            return;
        }
    }

    function contentXForIndex(index): real {
        return Switcher.contentXForIndex(index, root.cardStride, hand.leftMargin);
    }

    // Stop any wheel glide immediately, usually because a drag, a key press or
    // another transition is taking over the hand.
    function stopWheelScroll(): void {
        root.wheelScrolling = false;
        if (wheelPhysics)
            wheelPhysics.running = false;
        if (wheelIdle)
            wheelIdle.stop();
    }

    // Push the hand toward a new place. The first event of a gesture starts
    // from wherever the hand currently is, so a key animation or a drag is
    // picked up cleanly instead of fought over.
    function pushWheel(delta): void {
        const push = Number(delta);
        if (root.wallpaperCount <= 0 || !Number.isFinite(push) || push === 0)
            return;

        scrollAnimation.stop();
        if (!root.wheelScrolling)
            root.scrollTarget = root.scrollX;

        const minX = root.contentXForIndex(0);
        const maxX = root.contentXForIndex(root.wallpaperCount - 1);
        root.scrollTarget = Switcher.pushScrollTarget(root.scrollTarget,
            push, minX, maxX);
        root.wheelScrolling = true;

        if (Motion.reducedMotion)
            root.scrollX = root.scrollTarget;
        else
            wheelPhysics.running = true;
        wheelIdle.restart();
    }

    // One frame of the follow. The response is brisk while the wheel is still
    // being fed and a touch softer during the final card snap.
    function advanceWheel(dt): void {
        if (!root.wheelScrolling || root.wallpaperCount <= 0)
            return;

        const step = Math.min(0.05, Math.max(0.001, Number(dt) || 0));
        const response = wheelIdle.running
            ? root.wheelResponseTime : root.wheelSnapTime;
        const next = Switcher.approachScroll(root.scrollX, root.scrollTarget,
            step, response);
        root.scrollX = next;

        if (Math.abs(root.scrollTarget - next) >= root.wheelSettleEpsilon)
            return;

        // The hand has caught its target. While the wheel is still being
        // turned the next event restarts the loop; otherwise this is the final
        // landing and the frame loop can go back to sleep.
        root.scrollX = root.scrollTarget;
        if (wheelIdle.running)
            wheelPhysics.running = false;
        else
            root.stopWheelScroll();
    }

    // Input stopped: commit to the card the hand is closest to. Snapping the
    // *target* (not the hand) keeps every notch the user turned, even when the
    // hand is still gliding behind a fast spin.
    function finishWheel(): void {
        if (!root.wheelScrolling)
            return;

        const nearest = root.wallpaperCount > 0
            ? Switcher.indexForContentX(root.scrollTarget, root.cardStride,
                hand.leftMargin, root.wallpaperCount) : -1;
        if (nearest < 0) {
            root.stopWheelScroll();
            return;
        }

        root.focusWallpaper(nearest);
        root.scrollTarget = root.contentXForIndex(nearest);
        if (Motion.reducedMotion) {
            root.scrollX = root.scrollTarget;
            root.stopWheelScroll();
            return;
        }

        wheelPhysics.running = true;
    }

    // Point the panel at one wallpaper: the focused card, the pending target
    // and the file the header describes all move together.
    function focusWallpaper(index): void {
        root.focusIndex = index;
        root.targetIndex = index;

        const url = root.wallpaperModel.get(index, "fileUrl");
        if (url)
            root.focusedFile = String(url);
    }

    function animateTo(index): void {
        if (index < 0)
            return;

        const destination = root.contentXForIndex(index);
        if (Math.abs(destination - root.scrollX) < 0.5) {
            scrollAnimation.stop();
            root.scrollX = destination;
            return;
        }

        const distance = Math.abs(destination - root.scrollX);
        scrollAnimation.stop();
        scrollAnimation.from = root.scrollX;
        scrollAnimation.to = destination;
        // Decelerate into the landing card. The expressive spring curve used
        // elsewhere overshoots, which reads as a wobble while the whole fan is
        // rolling; a plain ease-out keeps the hand tracking one direction.
        scrollAnimation.duration = Motion.reducedMotion
            ? 1 : Math.max(320, Math.min(520, 300 + distance * 0.45));
        scrollAnimation.start();
    }

    function centerOnIndex(index, animated): void {
        if (root.wallpaperCount <= 0)
            return;

        const clamped = Switcher.clampIndex(index, root.wallpaperCount);
        if (clamped < 0)
            return;

        root.stopWheelScroll();
        root.focusWallpaper(clamped);

        if (animated) {
            root.animateTo(clamped);
            return;
        }

        scrollAnimation.stop();
        root.scrollX = root.contentXForIndex(clamped);
        root.syncHandWindow();
    }

    function syncFocusFromScroll(): void {
        if (root.wallpaperCount <= 0 || hand.width <= 0 || scrollAnimation.running)
            return;

        // Only follow the scroll while the user is actually dragging or
        // feeding the wheel. Programmatic recentring also moves scrollX and
        // must not be mistaken for navigation, and once the wheel has stopped
        // the panel has already committed to a card: the final glide must not
        // drag focus back through the cards on the way there.
        if (!handDrag.active && !(root.wheelScrolling && wheelIdle.running))
            return;

        const index = Switcher.indexForContentX(root.scrollX, root.cardStride,
            hand.leftMargin, root.wallpaperCount);
        if (index < 0)
            return;

        if (index !== root.focusIndex)
            root.focusWallpaper(index);
    }

    function settle(): void {
        if (root.wallpaperCount <= 0)
            return;

        const start = root.dragStartIndex >= 0
            ? root.dragStartIndex : root.focusIndex;
        const target = Switcher.resolveDropIndex(start, root.scrollX,
            root.cardStride, hand.leftMargin, root.wallpaperCount);
        root.dragStartIndex = -1;
        if (target >= 0)
            root.centerOnIndex(target, true);
    }

    function stepFocus(direction): void {
        if (root.wallpaperCount <= 0)
            return;

        const base = scrollAnimation.running ? root.targetIndex : root.focusIndex;
        const next = Switcher.stepIndex(base, direction, root.wallpaperCount);
        if (next >= 0 && next !== base)
            root.centerOnIndex(next, true);
    }

    function jumpTo(index): void {
        if (root.wallpaperCount <= 0)
            return;

        root.centerOnIndex(index, true);
    }

    function applyIndex(index): void {
        const count = root.wallpaperCount;
        if (index < 0 || index >= count)
            return;

        const url = String(root.wallpaperModel.get(index, "fileUrl"));
        if (url.length === 0 || root.isWallpaperFailed(url)
                || !WallpaperService.isSelectable(url))
            return;

        root.selectWallpaper(url);
        root.selectionPulseIndex = index;
        root.selectionPulseRevision += 1;
    }

    function activateFocused(): void {
        root.applyIndex(scrollAnimation.running ? root.targetIndex : root.focusIndex);
    }

    function handleCardActivated(index): void {
        if (!root.open || index < 0 || index >= root.wallpaperCount)
            return;

        // Clicking a card that is not already under the centre first rolls it
        // into place. Only a centred card is applied, so browsing never
        // switches wallpaper by accident.
        const centered = !scrollAnimation.running
            && !handDrag.active
            && Math.abs(root.scrollX - root.contentXForIndex(index)) < 1;
        if (centered) {
            root.applyIndex(index);
            return;
        }

        root.centerOnIndex(index, true);
    }

    // ListView's content offset is only a window onto the model: it decides
    // which delegates exist. Mirror the hand's own position into it so the
    // focused card always has a live delegate, but never read it back for
    // geometry. FolderListModel resets can shift ListView's internal originX;
    // that no longer matters because the fan is laid out from scrollX.
    function syncHandWindow(): void {
        const target = root.scrollX + hand.originX;
        if (Math.abs(hand.contentX - target) > 0.01)
            hand.contentX = target;
    }

    // FolderListModel resets the whole list when a file is added or removed,
    // and the ListView finishes that layout on a later frame. Recentring
    // immediately and once more after the layout tick keeps the hand from
    // being left at a stale offset.
    function scheduleSyncCurrentWallpaper(): void {
        if (!root.open)
            return;
        Qt.callLater(() => root.syncCurrentWallpaper());
        syncSettleTimer.restart();
    }

    function syncCurrentWallpaper(): void {
        if (!root.open || root.wallpaperCount <= 0)
            return;

        // Keep the card the user is looking at across model reloads (adding a
        // wallpaper, rescanning the folder, etc.). Fall back to the applied
        // wallpaper if the focused file disappeared.
        const target = Switcher.resolveFocusIndex(root.wallpaperModel,
            root.focusedFile, root.selectedIndex);
        if (target < 0)
            return;

        // A reload resets the ListView's scroll origin, which would leave every
        // card outside the visible slots. Reapply the focused position without
        // animating so the hand stays exactly where the user left it.
        root.centerOnIndex(target, false);
    }

    onOpenChanged: {
        if (!root.open) {
            root.stopWheelScroll();
            if (deleteDialog.opened)
                deleteDialog.close();
            return;
        }

        // Cache discovery is deliberately deferred during shell startup. An
        // explicit panel open makes it user-facing work and accelerates it.
        WallpaperService.scheduleVideoReconcile();
        WallpaperService.expeditePendingWork();

        root.stopWheelScroll();

        // Anchor the opening focus to the applied wallpaper by URL. The
        // folder model can still be re-sorting when the panel reopens (right
        // after a delete), and resolving an index at that moment would lock
        // the hand onto the wrong card. Keeping the URL lets the model-ready
        // sync find the real card once the list settles.
        root.focusedFile = String(WallpaperService.selectedFile);
        if (root.wallpaperCount <= 0) {
            root.focusedFile = "";
            root.focusIndex = 0;
            root.targetIndex = 0;
        } else if (root.wallpaperModel.status === FolderListModel.Ready) {
            root.syncCurrentWallpaper();
        } else {
            root.focusIndex = 0;
            root.targetIndex = 0;
        }

        Qt.callLater(() => {
            switcher.forceActiveFocus(Qt.PopupFocusReason);
            if (root.wallpaperCount > 0
                    && root.wallpaperModel.status === FolderListModel.Ready)
                root.syncCurrentWallpaper();
        });
    }

    onWidthChanged: {
        if (root.open)
            Qt.callLater(() => root.centerOnIndex(root.focusIndex, false));
    }

    onScrollXChanged: {
        root.syncHandWindow();
        root.syncFocusFromScroll();
    }

    onWallpaperCountChanged: root.scheduleSyncCurrentWallpaper()

    Connections {
        target: root.wallpaperModel

        function onFolderChanged(): void {
            root.failedWallpapers = ({});
            root.scheduleSyncCurrentWallpaper();
        }

        function onStatusChanged(): void {
            if (root.wallpaperModel.status === FolderListModel.Ready)
                root.scheduleSyncCurrentWallpaper();
        }
    }

    NumberAnimation {
        id: fanAnimation

        target: root
        property: "fanProgress"
        onFinished: root.noteTransitionAnimationFinished()
    }

    NumberAnimation {
        id: cardAnimation

        target: root
        property: "cardProgress"
        // The per-card smoothstep provides the easing; the master clock stays
        // linear so the delays line up with the intended stagger.
        easing.type: Easing.Linear
        onFinished: root.noteTransitionAnimationFinished()
    }

    NumberAnimation {
        id: backdropAnimation

        target: root
        property: "backdropOpacity"
        easing.type: Easing.InOutCubic
        onFinished: root.noteTransitionAnimationFinished()
    }

    // The hand chases its target once per frame, so the follow is independent
    // of how often wheel events arrive.
    FrameAnimation {
        id: wheelPhysics

        running: false
        onTriggered: root.advanceWheel(frameTime)
    }

    Timer {
        id: wheelIdle

        interval: root.wheelIdleDelay
        repeat: false
        onTriggered: root.finishWheel()
    }

    Timer {
        id: syncSettleTimer

        interval: 16
        repeat: false
        onTriggered: {
            if (root.open)
                root.syncCurrentWallpaper();
        }
    }

    FocusScope {
        id: switcher

        anchors.fill: parent
        focus: root.open

        // A single wheel handler covers the whole switcher, so scrolling works
        // over the cards, the header and the empty backdrop alike.
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

            onWheel: wheel => {
                if (!root.interactive || root.wallpaperCount <= 0) {
                    wheel.accepted = false;
                    return;
                }

                const pixel = wheel.pixelDelta;
                const angle = wheel.angleDelta;
                const pixelDelta = Math.abs(pixel.x) > Math.abs(pixel.y)
                    ? pixel.x : pixel.y;
                const angleDelta = Math.abs(angle.x) > Math.abs(angle.y)
                    ? angle.x : angle.y;

                // One rule for every device: a discrete angle notch pushes the
                // hand about a card, continuous pixel travel pushes it about
                // as far as the fingers moved. Angle wins when both are present
                // because compositors often attach a tiny pixel delta to a real
                // notch; without that, one notch would take dozens of events.
                const delta = Switcher.wheelScrollDelta(angleDelta, pixelDelta,
                    root.wheelAnglePerNotch, root.wheelNotchDistance,
                    root.wheelPixelGain);
                if (delta === 0) {
                    wheel.accepted = false;
                    return;
                }

                root.pushWheel(delta);
                wheel.accepted = true;
            }
        }

        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Left:
            case Qt.Key_Up:
            case Qt.Key_Backtab:
                root.stepFocus(-1);
                event.accepted = true;
                break;
            case Qt.Key_Right:
            case Qt.Key_Down:
            case Qt.Key_Tab:
                root.stepFocus(1);
                event.accepted = true;
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                root.activateFocused();
                event.accepted = true;
                break;
            case Qt.Key_Home:
                root.jumpTo(0);
                event.accepted = true;
                break;
            case Qt.Key_End:
                root.jumpTo(root.wallpaperCount - 1);
                event.accepted = true;
                break;
            case Qt.Key_Delete:
                root.requestDeleteFocused();
                event.accepted = true;
                break;
            case Qt.Key_Escape:
                root.closeSwitcher();
                event.accepted = true;
                break;
            }
        }

        // Dim the desktop and deepen the shade near the hand so the cards and
        // type stay readable over any wallpaper.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.38) }
                GradientStop { position: 0.35; color: Qt.rgba(0, 0, 0, 0.16) }
                GradientStop { position: 0.65; color: Qt.rgba(0, 0, 0, 0.42) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.84) }
            }
            opacity: root.backdropOpacity * root.backdropStrength
        }

        DismissibleOverlay {
            excludedItem: rail
            enabled: root.interactive
            onDismissed: root.closeSwitcher()
        }

        Item {
            id: rail

            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            height: root.railHeight
            scale: 0.97 + root.fanProgress * 0.03
            transformOrigin: Item.Bottom

            transform: Translate {
                y: (1 - root.fanProgress) * (root.railHeight + 40)
            }

            ListView {
                id: hand

                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                }
                height: root.cardAreaHeight

                orientation: ListView.Horizontal
                model: root.wallpaperModel
                spacing: root.cardStride - root.cardWidth
                leftMargin: Math.max(0, Math.round((width - root.cardWidth) / 2))
                rightMargin: Math.max(0, Math.round((width - root.cardWidth) / 2))
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                // Keep a little more than the visible fan warm so a fast drag
                // does not create and destroy delegates at the edge of the
                // viewport mid-motion.
                cacheBuffer: root.cardWidth * 3
                // Let the hand move on subpixel offsets; at rest the offsets are
                // whole pixels, during a roll they stay smooth rather than
                // stepping a pixel at a time.
                pixelAligned: false
                reuseItems: true
                // Dragging is owned by the panel's DragHandler below, so the
                // view never moves itself: it only recycles delegates for the
                // window the hand asks for.
                interactive: false
                keyNavigationEnabled: false
                focus: false

                // originX can shift when FolderListModel resets. It must not
                // reach the fan, but the delegate window still has to line up
                // with the hand after the shift.
                onOriginXChanged: Qt.callLater(() => root.syncHandWindow())

                DragHandler {
                    id: handDrag

                    target: null
                    acceptedButtons: Qt.LeftButton
                    dragThreshold: 4
                    xAxis.enabled: true
                    yAxis.enabled: false

                    onActiveChanged: {
                        if (active) {
                            root.stopWheelScroll();
                            scrollAnimation.stop();
                            root.dragStartScroll = root.scrollX;
                            root.dragStartIndex = Switcher.indexForContentX(
                                root.scrollX, root.cardStride, hand.leftMargin,
                                root.wallpaperCount);
                            return;
                        }
                        root.settle();
                    }
                    onTranslationChanged: {
                        if (!active)
                            return;
                        const low = root.contentXForIndex(0);
                        const high = root.contentXForIndex(root.wallpaperCount - 1);
                        root.scrollX = Math.max(low, Math.min(high,
                            root.dragStartScroll - translation.x));
                    }
                }

                NumberAnimation {
                    id: scrollAnimation

                    target: root
                    property: "scrollX"
                    easing.type: Easing.OutCubic
                }

                delegate: Item {
                    id: delegateRoot

                    required property int index
                    required property url fileUrl
                    required property string fileName

                    width: root.cardWidth
                    height: hand.height

                    // Slot offset from the middle of the fan. It is fractional
                    // while the hand rolls, which lets every card transform be a
                    // pure function of the scroll position.
                    readonly property real slots: delegateRoot.index
                        - (root.scrollX + hand.leftMargin) / root.cardStride
                    readonly property real distance: Math.abs(delegateRoot.slots)
                    readonly property real angle: delegateRoot.slots * root.fanStep
                        * Math.PI / 180
                    readonly property real dealDelay: Switcher.staggerDelay(
                        delegateRoot.distance,
                        root.cardEntering ? root.enterStaggerStep
                                          : root.exitStaggerStep,
                        root.cardEntering ? root.enterStaggerMaxDelay
                                          : root.exitStaggerMaxDelay)
                    // Outer cards travel for longer, so their slide up is
                    // slower than the centred card's.
                    readonly property real dealSpan: root.cardEntering
                        ? Switcher.staggerSpan(delegateRoot.distance,
                            root.enterStaggerWindow,
                            root.enterStaggerSpanStep,
                            1 - delegateRoot.dealDelay)
                        : root.exitStaggerWindow
                    // One continuous value drives both directions: going up it
                    // is the entrance, going back down it is the exit. The
                    // mirror happens for free because the stagger window is
                    // part of the same curve.
                    readonly property real rise: root.cardEntering
                        ? Switcher.staggerEnter(root.cardProgress,
                            delegateRoot.dealDelay, delegateRoot.dealSpan,
                            root.enterStaggerSpring
                                * delegateRoot.selectionStrength)
                        : Switcher.staggerIn(root.cardProgress,
                            delegateRoot.dealDelay, root.exitStaggerWindow)
                    readonly property real edgeFade: delegateRoot.distance <= root.fadeStart
                        ? 1 : Math.max(0, (root.visibleSlots - delegateRoot.distance)
                            / Math.max(0.001, root.visibleSlots - root.fadeStart))
                    readonly property real clampedSelection: Math.max(0,
                        Math.min(1.1, delegateRoot.selectionStrength))
                    readonly property real focusStrength: delegateRoot.clampedSelection
                        * delegateRoot.rise
                    readonly property real focusLift: root.focusLift
                        * Math.pow(delegateRoot.clampedSelection, 1.3) * delegateRoot.rise
                    readonly property real fanOffset: Switcher.fanOffset(
                        delegateRoot.slots,
                        root.cardStride,
                        root.fanSpacingFalloff,
                        root.fanMinimumSpacing)
                    readonly property real fanDrop: root.fanRadius
                        * (1 - Math.cos(delegateRoot.angle))
                    readonly property bool isCurrent: String(WallpaperService.selectedFile)
                        === String(delegateRoot.fileUrl)
                    // The panel bumps the revision when a card is applied; only
                    // the matching card plays the acknowledgement pop.
                    property int pulseRevision: root.selectionPulseRevision

                    onPulseRevisionChanged: {
                        if (delegateRoot.index === root.selectionPulseIndex)
                            card.playSelectionPulse();
                    }

                    // Lift and scale follow the card's distance from the middle
                    // instead of a discrete "selected" flag. The hand-off is then
                    // a continuous function of the scroll position: no state
                    // animation to interrupt and no z-order pop at the crossover.
                    readonly property real selectionStrength: Switcher.selectionStrength(
                        delegateRoot.distance)

                    // Cards closer to the middle always sit above the ones
                    // further out, by a continuously varying amount.
                    z: 1000 - delegateRoot.distance * 100

                    Item {
                        id: cardHolder

                        width: root.cardWidth
                        height: root.cardHeight
                        // x, rotation and the fan arc stay at their resting
                        // values in both directions. Only the vertical rise and
                        // scale animate, so the cards retract down the exact
                        // path they came up on and never fade.
                        x: delegateRoot.fanOffset
                            - delegateRoot.slots * root.cardStride
                        y: delegateRoot.height - height - root.cardBottomMargin
                            + delegateRoot.fanDrop
                            - delegateRoot.focusLift
                            + (1 - delegateRoot.rise) * root.cardTravelDistance
                        rotation: delegateRoot.slots * root.fanStep
                        scale: (0.95 + delegateRoot.rise * 0.05)
                            * (0.95 + delegateRoot.clampedSelection * 0.14)
                        opacity: delegateRoot.edgeFade
                        visible: delegateRoot.edgeFade > 0
                        transformOrigin: Item.Bottom

                        WallpaperCard {
                            id: card

                            anchors.fill: parent
                            fileUrl: delegateRoot.fileUrl
                            fileName: delegateRoot.fileName
                            position: delegateRoot.index
                            focusStrength: delegateRoot.focusStrength
                            current: delegateRoot.isCurrent
                            failed: root.isWallpaperFailed(delegateRoot.fileUrl)

                            onActivated: root.handleCardActivated(delegateRoot.index)
                            onImageFailed: root.markWallpaperFailed(delegateRoot.fileUrl)
                        }
                    }
                }
            }

            Column {
                id: header

                anchors {
                    horizontalCenter: parent.horizontalCenter
                    bottom: hand.top
                    bottomMargin: 2
                }
                spacing: 2

                RowLayout {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8

                    M3Text {
                        text: qsTr("WALLPAPERS")
                        color: Theme.scheme.primary
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.letterSpacing: 2.2
                    }

                    Rectangle {
                        width: 3
                        height: 3
                        radius: 1.5
                        color: Theme.scheme.primary
                        opacity: 0.6
                    }

                    M3Text {
                        text: root.wallpaperCount
                        color: Theme.scheme.primary
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.letterSpacing: 1.1
                        opacity: 0.8
                    }

                    M3IconButton {
                        buttonSize: 24
                        iconSize: 14
                        iconName: "refresh"
                        accessibleLabel: qsTr("Rebuild video cache")
                        focusPolicy: Qt.NoFocus
                        enabled: !WallpaperService.busy
                            && WallpaperService.knownSources.length > 0
                        onClicked: WallpaperService.rebuildCache()
                    }

                    M3IconButton {
                        buttonSize: 24
                        iconSize: 14
                        iconName: "delete"
                        accessibleLabel: qsTr("Delete wallpaper")
                        contentColor: Theme.scheme.error
                        focusPolicy: Qt.NoFocus
                        enabled: root.wallpaperCount > 0
                        onClicked: root.requestDeleteFocused()
                    }
                }

                M3Text {
                    width: Math.min(root.surfaceWidth - 280, 760)
                    text: root.focusedName
                    color: Theme.scheme.onSurface
                    font.family: Typography.displayFamily
                    font.pixelSize: 26
                    font.weight: Font.Medium
                    font.letterSpacing: 0.3
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }

                M3Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("← →  browse     ·     Enter  apply     ·     Del  remove     ·     Esc  close")
                    color: Theme.scheme.onSurface
                    opacity: 0.68
                    font.pixelSize: 12
                    font.letterSpacing: 0.15
                }
            }
        }

        M3Dialog {
            id: deleteDialog

            title: qsTr("Delete wallpaper?")
            message: qsTr("\"%1\" will be permanently deleted from disk.").arg(root.deleteTargetName)
            confirmText: qsTr("Delete")
            cancelText: qsTr("Cancel")
            destructive: true
            onConfirmed: root.confirmDeleteFocused()
            onClosed: {
                root.deleteTargetUrl = "";
                root.deleteTargetName = "";
                if (root.open)
                    Qt.callLater(() => switcher.forceActiveFocus(Qt.PopupFocusReason));
            }
        }
    }
}
