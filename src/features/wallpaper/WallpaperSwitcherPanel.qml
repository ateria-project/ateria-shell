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
    readonly property real fanStep: 9
    readonly property real fanRadius: root.cardStride
        / Math.sin(root.fanStep * Math.PI / 180)
    readonly property real visibleSlots: 5.2
    readonly property real fadeStart: 4.6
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

    // Image decode failures are remembered outside delegates because ListView
    // delegates may be destroyed/reused while scrolling.
    property var failedWallpapers: ({})
    property bool lastCycleForward: true
    property string pendingVideoSelection: ""

    // 0 = hand hidden below the screen, 1 = fully fanned. Driven by the surface
    // transition rather than the generic slide helpers.
    property real fanProgress: 0
    property int transitionGeneration: -1

    readonly property var wallpaperModel: WallpaperService.wallpapers
    readonly property int wallpaperCount: root.wallpaperModel.count
    readonly property int selectedIndex: {
        const selected = String(WallpaperService.selectedFile);
        return selected.length > 0 ? root.wallpaperModel.indexOf(selected) : -1;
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
        fanAnimation.stop();
        fanAnimation.from = root.fanProgress;
        fanAnimation.to = entering ? 1 : 0;

        if (Motion.reducedMotion) {
            root.fanProgress = fanAnimation.to;
            root.completeTransition(generation);
            return;
        }

        const remaining = Math.abs(fanAnimation.to - root.fanProgress);
        if (entering) {
            fanAnimation.duration = Math.max(1, Math.round(400 * remaining));
            fanAnimation.easing.type = Motion.easingExpressiveSpatial;
            fanAnimation.easing.bezierCurve = Motion.expressiveDefaultSpatialCurve;
        } else {
            // Slightly faster than the open, with a gentle in-out so the fan
            // visibly collapses instead of flashing away.
            fanAnimation.duration = Math.max(1, Math.round(380 * remaining));
            fanAnimation.easing.type = Easing.InOutCubic;
        }
        fanAnimation.start();
    }

    function closeSwitcher(): void {
        SurfaceController.close("wallpaper");
    }

    function selectWallpaper(url, isVideo): void {
        const selectedUrl = String(url);
        if (isVideo && !WallpaperService.isSelectable(selectedUrl))
            return;

        if (isVideo) {
            // Close without starting MediaPlayer work. Once the panel is gone,
            // the wallpaper renderer can load and reveal the video smoothly.
            root.pendingVideoSelection = selectedUrl;
            root.closeSwitcher();
            return;
        }

        root.pendingVideoSelection = "";
        WallpaperService.setSelectedFile(selectedUrl);
        root.closeSwitcher();
    }

    onFullyClosed: {
        if (root.pendingVideoSelection.length === 0)
            return;

        const selectedUrl = root.pendingVideoSelection;
        root.pendingVideoSelection = "";
        WallpaperService.setSelectedFile(selectedUrl);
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

    function animateTo(index): void {
        if (index < 0)
            return;

        const destination = root.contentXForIndex(index);
        if (Math.abs(destination - hand.contentX) < 0.5) {
            scrollAnimation.stop();
            hand.contentX = destination;
            return;
        }

        const distance = Math.abs(destination - hand.contentX);
        scrollAnimation.stop();
        scrollAnimation.from = hand.contentX;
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

        root.focusIndex = clamped;
        root.targetIndex = clamped;

        const url = String(root.wallpaperModel.get(clamped, "fileUrl"));
        if (url.length > 0)
            root.focusedFile = url;

        if (animated) {
            root.animateTo(clamped);
            return;
        }

        scrollAnimation.stop();
        hand.contentX = root.contentXForIndex(clamped);
    }

    function syncFocusFromScroll(): void {
        if (root.wallpaperCount <= 0 || hand.width <= 0 || scrollAnimation.running)
            return;

        // Only follow the scroll while the user is actually dragging or
        // flicking the hand. Programmatic recentring also moves contentX and
        // must not be mistaken for navigation.
        if (!hand.moving && !hand.flicking)
            return;

        const index = Switcher.indexForContentX(hand.contentX, root.cardStride,
            hand.leftMargin, root.wallpaperCount);
        if (index < 0)
            return;

        if (index !== root.focusIndex) {
            root.focusIndex = index;
            root.targetIndex = index;
            const url = String(root.wallpaperModel.get(index, "fileUrl"));
            if (url.length > 0)
                root.focusedFile = url;
        }
    }

    function settle(): void {
        if (root.wallpaperCount <= 0)
            return;

        const start = root.dragStartIndex >= 0
            ? root.dragStartIndex : root.focusIndex;
        const target = Switcher.resolveDropIndex(start, hand.contentX,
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

        root.selectWallpaper(url, WallpaperService.isVideoSource(url));
    }

    function activateFocused(): void {
        root.applyIndex(scrollAnimation.running ? root.targetIndex : root.focusIndex);
    }

    function handleCardActivated(index): void {
        if (!root.open || index < 0 || index >= root.wallpaperCount)
            return;

        // Clicking a card that is not already under the centre first rolls it
        // into place. Only a centred card is applied, so browsing never closes
        // the panel by accident.
        const centered = !scrollAnimation.running
            && !hand.moving
            && !hand.flicking
            && Math.abs(hand.contentX - root.contentXForIndex(index)) < 1;
        if (centered) {
            root.applyIndex(index);
            return;
        }

        root.centerOnIndex(index, true);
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
        if (!root.open)
            return;

        // Cache discovery is deliberately deferred during shell startup. An
        // explicit panel open makes it user-facing work and accelerates it.
        WallpaperService.scheduleVideoReconcile();
        WallpaperService.expeditePendingWork();

        root.pendingVideoSelection = "";
        const selected = root.selectedIndex >= 0
            ? Math.max(0, Math.min(root.wallpaperCount - 1, root.selectedIndex)) : 0;
        root.focusIndex = selected;
        root.targetIndex = selected;
        root.focusedFile = root.wallpaperCount > 0
            ? String(root.wallpaperModel.get(selected, "fileUrl")) : "";

        Qt.callLater(() => {
            switcher.forceActiveFocus(Qt.PopupFocusReason);
            root.centerOnIndex(root.focusIndex, false);
        });
    }

    onWidthChanged: {
        if (root.open)
            Qt.callLater(() => root.centerOnIndex(root.focusIndex, false));
    }

    onWallpaperCountChanged: {
        if (root.open)
            Qt.callLater(() => root.syncCurrentWallpaper());
    }

    Connections {
        target: root.wallpaperModel

        function onFolderChanged(): void {
            root.failedWallpapers = ({});
            if (root.open)
                Qt.callLater(() => root.syncCurrentWallpaper());
        }

        function onStatusChanged(): void {
            if (root.wallpaperModel.status === FolderListModel.Ready && root.open)
                Qt.callLater(() => root.syncCurrentWallpaper());
        }
    }

    NumberAnimation {
        id: fanAnimation

        target: root
        property: "fanProgress"
        onFinished: root.completeTransition(root.transitionGeneration)
    }

    FocusScope {
        id: switcher

        anchors.fill: parent
        focus: root.open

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
            opacity: Math.min(1, root.fanProgress * 1.4)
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
                interactive: true
                keyNavigationEnabled: false
                focus: false

                onMovementStarted: {
                    // A key press may still be easing the hand; let the pointer
                    // take over immediately instead of two animations writing
                    // contentX at the same time.
                    scrollAnimation.stop();
                    root.dragStartIndex = Switcher.indexForContentX(hand.contentX,
                        root.cardStride, hand.leftMargin, root.wallpaperCount);
                }
                onMovementEnded: root.settle()
                onContentXChanged: root.syncFocusFromScroll()

                NumberAnimation {
                    id: scrollAnimation

                    target: hand
                    property: "contentX"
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
                        - (hand.contentX + hand.leftMargin) / root.cardStride
                    readonly property real distance: Math.abs(delegateRoot.slots)
                    readonly property real angle: delegateRoot.slots * root.fanStep
                        * Math.PI / 180
                    readonly property real entranceDelay: Math.min(0.55,
                        delegateRoot.distance * 0.14)
                    readonly property real deal: Math.max(0, Math.min(1,
                        (root.fanProgress - delegateRoot.entranceDelay)
                            / Math.max(0.001, 1 - delegateRoot.entranceDelay)))
                    readonly property real edgeFade: delegateRoot.distance <= root.fadeStart
                        ? 1 : Math.max(0, (root.visibleSlots - delegateRoot.distance)
                            / Math.max(0.001, root.visibleSlots - root.fadeStart))
                    readonly property real clampedSelection: Math.max(0,
                        Math.min(1.1, delegateRoot.selectionStrength))
                    readonly property real focusStrength: delegateRoot.clampedSelection
                        * delegateRoot.deal
                    readonly property real focusLift: root.focusLift
                        * Math.pow(delegateRoot.clampedSelection, 1.3) * delegateRoot.deal
                    readonly property real fanOffset: root.fanRadius
                        * Math.sin(delegateRoot.angle) * delegateRoot.deal
                    readonly property real fanDrop: root.fanRadius
                        * (1 - Math.cos(delegateRoot.angle)) * delegateRoot.deal
                    readonly property bool isCurrent: String(WallpaperService.selectedFile)
                        === String(delegateRoot.fileUrl)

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
                        x: delegateRoot.fanOffset - delegateRoot.slots * root.cardStride
                        y: delegateRoot.height - height - root.cardBottomMargin
                            + delegateRoot.fanDrop - delegateRoot.focusLift
                            + (1 - delegateRoot.deal) * 18
                        rotation: delegateRoot.slots * root.fanStep * delegateRoot.deal
                        scale: (0.96 + delegateRoot.deal * 0.04)
                            * (0.95 + delegateRoot.clampedSelection * 0.14)
                        opacity: delegateRoot.edgeFade * delegateRoot.deal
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
                            onScrollStep: direction => root.stepFocus(direction)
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
                    text: qsTr("← →  browse     ·     Enter  apply     ·     Esc  close")
                    color: Theme.scheme.onSurface
                    opacity: 0.68
                    font.pixelSize: 12
                    font.letterSpacing: 0.15
                }
            }
        }
    }
}
