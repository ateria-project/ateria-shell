import QtQuick
import QtQuick.Templates as T
import QtQuick.Effects
import Quickshell.Wayland
import qs.src.design.components
import qs.src.features.bluetooth
import qs.src.features.media
import qs.src.features.quicksettings.pages
import qs.src.services.appicons
import qs.src.services.bluetooth
import qs.src.services.brightness
import qs.src.services.media
import qs.src.app
import qs.src.features.shared
import qs.src.design

TransientPanelWindow {
    id: root

    property real panelWidth: 396
    property real maximumPanelHeight: 500

    // Android places the media player under the shade with a small gap.
    readonly property real mediaCardGap: 8
    // Keep the media card mounted across page changes so switching pages does
    // not tear down the player or reset its interaction state.
    readonly property bool mediaCardVisible: MprisService.available
    readonly property real mediaSlideHeight: root.mediaCardVisible
        ? root.mediaCardGap + mediaCardHost.height : 0

    open: SurfaceController.quickSettingsOpen
    targetScreen: SurfaceController.quickSettingsScreen
    transitionsEnabled: true
    readonly property Item activePage: navigationStack.currentItem
    readonly property real targetPanelWidth: root.activePage && root.activePage.implicitWidth > 0
        ? root.activePage.implicitWidth
        : root.panelWidth
    readonly property real targetPanelHeight: root.activePage && root.activePage.implicitHeight > 0
        ? Math.min(root.activePage.implicitHeight, root.maximumPanelHeight)
        : root.maximumPanelHeight
    // Use the animated width so the panel stays centered while pages resize.
    readonly property real panelX: SurfaceController.anchoredX(
        SurfaceController.anchorXFor("quicksettings"), panelViewport.width,
        root.surfaceWidth, 6, root.surfaceWidth - panelViewport.width - 6)

    color: "transparent"
    WlrLayershell.keyboardFocus: root.interactive
        && (navigationController.keyboardInputActive
            || (BluetoothPairingController.useInlinePrompt
                && (BluetoothService.pairingRequest?.type === "pinCode" || BluetoothService.pairingRequest?.type === "passkey")))
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None
    // Keep the input surface full-screen while open so clicks outside the
    // panel can dismiss it.
    // Keep the native layer surface stable. Animating its size causes a
    // Wayland configure and a full page relayout on every frame.
    implicitWidth: root.panelWidth
    implicitHeight: root.maximumPanelHeight
    onTransitionRequested: (entering, generation) => panelTransition.transition(entering, generation)

    // Reset only when the window lifecycle has actually ended. Keeping page
    // state independent from the requested open state prevents an eventual
    // exit transition from being relaid out underneath itself.
    onFullyClosed: navigationController.reset()

    // Brightness polling and artwork palette extraction are only useful while
    // the panel is visible.
    onOpenChanged: {
        BrightnessService.setViewActive(root.open, root.screen);
        MediaPalette.setActive(root.open);
    }
    Component.onCompleted: {
        BrightnessService.setViewActive(root.open, root.screen);
        MediaPalette.setActive(root.open);
    }
    Component.onDestruction: {
        BrightnessService.setViewActive(false);
        MediaPalette.setActive(false);
    }

    anchors {
        top: true
        right: true
        bottom: true
        left: true
    }

    DismissibleOverlay {
        excludedItem: panelPresentation
        additionalExcludedItems: [mediaCard]
        enabled: root.interactive
        onDismissed: SurfaceController.close("quicksettings")
    }

    QuickSettingsController {
        id: navigationController

        screen: root.screen

        onPageRequested: page => {
            const component = root.componentForPage(page);
            if (component && !navigationStack.busy) {
                navigationStack.travelDistance = panelViewport.width;
                navigationStack.push(component, {}, M3PageStack.PushTransition);
            }
        }
        onBackRequested: {
            if (navigationStack.depth > 1 && !navigationStack.busy) {
                navigationStack.travelDistance = panelViewport.width;
                navigationStack.pop();
            }
        }
        onResetRequested: {
            if (navigationStack.depth > 1)
                navigationStack.pop(null, M3PageStack.Immediate);
        }
    }

    function componentForPage(page: string): Component {
        switch (page) {
        case "audio":
            return audioPageComponent;
        case "bluetooth":
            return bluetoothPageComponent;
        case "brightness":
            return brightnessPageComponent;
        case "wifi":
            return wifiPageComponent;
        case "wifi-add":
            return addWifiNetworkPageComponent;
        case "wifi-saved":
            return savedWifiNetworksPageComponent;
        default:
            return null;
        }
    }

    Item {
        id: panelViewport

        x: root.panelX
        y: root.panelY(panelViewport.height, 6)
        width: root.targetPanelWidth
        height: root.targetPanelHeight
        // Keep page content inside the panel even before the rounded mask
        // layer becomes active on the first frame of a slide.
        clip: true
        readonly property bool roundedClipActive: navigationStack.busy
            || panelWidthAnimation.running
            || panelHeightAnimation.running

        layer.enabled: panelViewport.roundedClipActive
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: panelMask
        }

        Behavior on width {
            PanelResizeAnimation { id: panelWidthAnimation }
        }

        Behavior on height {
            PanelResizeAnimation { id: panelHeightAnimation }
        }

        PresentationLayer {
            id: panelPresentation

            anchors.fill: parent

            QuickSettingsPageStack {
                id: navigationStack

                anchors.fill: parent
                initialItem: mainPageComponent
            }
        }
    }

    Rectangle {
        id: panelMask

        anchors.fill: panelViewport
        radius: 16
        color: "black"
        antialiasing: true
        visible: false
        layer.enabled: panelViewport.roundedClipActive
    }

    // System media player, as a separate card under the panel with a gap.
    Item {
        id: mediaCardHost

        x: root.panelX
        y: root.opensFromBottom
            ? panelViewport.y - root.mediaCardGap - mediaCardHost.height
            : panelViewport.y + panelViewport.height + root.mediaCardGap
        width: panelViewport.width
        height: mediaCard.implicitHeight
        visible: root.mediaCardVisible
        enabled: root.interactive

        PresentationLayer {
            id: mediaPresentation

            anchors.fill: parent
            // The card travels with the panel so the gap stays constant; the
            // slide distance below includes it, so both clear the screen.
            offsetY: panelPresentation.offsetY

            MediaPlayerCard {
                id: mediaCard

                width: parent.width
                title: MprisService.title
                artist: MprisService.artist
                artworkUrl: MprisService.artworkUrl
                trackKey: MprisService.trackKey
                appIconSource: AppIconResolver.source(MprisService.appIconName, 64)
                paletteColors: MediaPalette.colors
                animationActive: root.mounted && root.mediaCardVisible
                playing: MprisService.isPlaying
                canGoNext: MprisService.canGoNext
                canGoPrevious: MprisService.canGoPrevious
                canSeek: MprisService.canSeek
                position: MprisService.positionAt()
                positionProvider: () => MprisService.positionAt()
                duration: MprisService.length
                onPlayPauseRequested: MprisService.togglePlayback()
                onNextRequested: MprisService.nextTrack()
                onPreviousRequested: MprisService.previousTrack()
                onSeekRequested: seconds => MprisService.seekTo(seconds)
            }
        }
    }

    SlideTransition {
        id: panelTransition

        target: panelPresentation
        hiddenOffsetY: root.verticalSlideOffset(
            panelViewport.height + root.mediaSlideHeight, 6)
        onTransitionFinished: generation => root.completeTransition(generation)
    }

    Component {
        id: mainPageComponent

        MainPage {
            controller: navigationController
        }
    }

    Component {
        id: audioPageComponent

        AudioPage {
            controller: navigationController
        }
    }

    Component {
        id: brightnessPageComponent

        BrightnessPage {
            controller: navigationController
        }
    }

    Component {
        id: bluetoothPageComponent

        BluetoothPage {
            controller: navigationController
        }
    }

    Component {
        id: wifiPageComponent

        WifiPage {
            controller: navigationController
        }
    }

    Component {
        id: addWifiNetworkPageComponent

        AddWifiNetworkPage {
            controller: navigationController
        }
    }

    Component {
        id: savedWifiNetworksPageComponent

        SavedWifiNetworksPage {
            controller: navigationController
        }
    }
}
