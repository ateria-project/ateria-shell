pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.src.design.components
import qs.src.features.lock.components
import qs.src.services.wallpaper
import qs.src.services.session
import qs.src.design

/*
 * Session lock surface.
 *
 * Blurred wallpaper and a single credential pill. The surface fades in when it
 * is created, and unlocking fades the pill out before asking LockService to
 * release the compositor lock on the animation's final frame.
 */
Item {
    id: root

    property var screen: null

    property bool introStarted: false
    property bool exitStarted: false

    readonly property real uiScale: Math.max(0.78, Math.min(1.65, root.height / 1080))
    readonly property real fieldWidth: Math.min(Math.round(500 * root.uiScale), Math.max(0, root.width - 64))
    readonly property real scrimOpacity: Theme.darkMode ? 0.16 : 0.10
    readonly property real pixelRatio: root.screen ? Math.max(1, Number(root.screen.devicePixelRatio ?? 1)) : 1
    readonly property int textureWidth: Math.max(1, Math.round(root.width * root.pixelRatio))
    readonly property int textureHeight: Math.max(1, Math.round(root.height * root.pixelRatio))

    readonly property string rawWallpaperSource: String(WallpaperService.source ?? "")
    readonly property bool wallpaperIsVideo: WallpaperService.isVideoSource(root.rawWallpaperSource)
    readonly property string wallpaperSource: {
        if (root.wallpaperIsVideo)
            return "";

        const playback = String(WallpaperService.playbackSource());
        return playback.length > 0 ? playback : root.rawWallpaperSource;
    }
    readonly property bool showRecoveryWarning: LockService.active
        && (!LockService.fallbackAvailable || LockService.guardianError.length > 0)
    readonly property string recoveryWarning: LockService.guardianError.length > 0
        ? LockService.guardianError
        : qsTr("Crash recovery unavailable — install swaylock, gtklock or hyprlock")

    function startIntro(): void {
        if (root.introStarted || root.width < 100 || root.height < 100)
            return;

        root.introStarted = true;
        root.exitStarted = false;
        fadeIn.restart();
        root.focusPrompt();
    }

    function resetSurface(): void {
        fadeIn.stop();
        exitAnim.stop();

        root.introStarted = false;
        root.exitStarted = false;

        backdrop.opacity = 0;
        clock.opacity = 0;
        passwordField.opacity = 0;
    }

    function focusPrompt(): void {
        if (!LockService.promptEnabled)
            return;

        Qt.callLater(() => passwordField.forceActiveFocus());
    }

    Component.onCompleted: {
        root.resetSurface();
        Qt.callLater(root.startIntro);
    }

    onWidthChanged: Qt.callLater(root.startIntro)
    onHeightChanged: Qt.callLater(root.startIntro)

    // Opaque base so the compositor's locked-session fallback colour (niri
    // paints solid red behind transparent lock surfaces) is never visible.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Theme.scheme.surfaceContainerLowest
            }
            GradientStop {
                position: 0.5
                color: Theme.scheme.surfaceContainerLow
            }
            GradientStop {
                position: 1.0
                color: Theme.scheme.surfaceContainer
            }
        }
    }

    // Blurred wallpaper ------------------------------------------------------
    Item {
        id: backdrop

        anchors.fill: parent
        opacity: 0

        Image {
            id: wallpaperImage

            anchors.fill: parent
            visible: root.wallpaperSource.length > 0
            source: root.wallpaperSource
            // Downsampled because the image is immediately blurred with blurMax: 80.
            sourceSize.width: Math.max(1, Math.round(root.textureWidth * 0.5))
            sourceSize.height: Math.max(1, Math.round(root.textureHeight * 0.5))
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            opacity: status === Image.Ready ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.scaledDuration(150)
                    easing.type: Easing.OutCubic
                }
            }

            // Blurred once into a layer texture; the source never changes, so
            // this does not run every frame.
            layer.enabled: status === Image.Ready
            layer.effect: MultiEffect {
                autoPaddingEnabled: false
                blurEnabled: true
                blur: 1
                blurMax: 80
                blurMultiplier: 1
            }
        }

        // A light scrim keeps the wallpaper from feeling washed out without
        // changing its colour or saturation.
        Rectangle {
            anchors.fill: parent
            color: Theme.scheme.scrim
            opacity: root.scrimOpacity
        }
    }

    Item {
        id: lockStack

        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2)
        width: Math.max(clock.implicitWidth, passwordField.implicitWidth)
        height: clock.implicitHeight + Math.round(112 * root.uiScale) + passwordField.implicitHeight

        LockClock {
            id: clock

            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            uiScale: root.uiScale
            opacity: 0
        }

        LockPasswordField {
            id: passwordField

            anchors {
                bottom: parent.bottom
                horizontalCenter: parent.horizontalCenter
            }
            uiScale: root.uiScale
            centerWidth: root.fieldWidth
            opacity: 0
        }
    }

    // Never promise crash recovery when no external locker is installed.
    M3Text {
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: Math.round(24 * root.uiScale)
        }
        width: Math.min(parent.width - 48, Math.round(560 * root.uiScale))
        text: root.recoveryWarning
        color: Theme.scheme.onSurfaceVariant
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        font.pixelSize: Math.round(12 * root.uiScale)
        opacity: root.showRecoveryWarning ? 0.72 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Motion.durationMedium
            }
        }
    }

    ParallelAnimation {
        id: fadeIn

        NumberAnimation {
            target: backdrop
            property: "opacity"
            to: 1
            duration: Motion.scaledDuration(240)
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: passwordField
            property: "opacity"
            to: 1
            duration: Motion.scaledDuration(220)
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: clock
            property: "opacity"
            to: 1
            duration: Motion.scaledDuration(260)
            easing.type: Easing.OutCubic
        }
    }

    SequentialAnimation {
        id: exitAnim

        // Let the success state read before the surface leaves.
        PauseAnimation {
            duration: Motion.scaledDuration(320)
        }

        ParallelAnimation {
            NumberAnimation {
                target: passwordField
                property: "opacity"
                to: 0
                duration: Motion.scaledDuration(170)
                easing.type: Easing.InCubic
            }

            NumberAnimation {
                target: clock
                property: "opacity"
                to: 0
                duration: Motion.scaledDuration(170)
                easing.type: Easing.InCubic
            }
        }

        // Release the compositor lock on the exact frame the UI is gone. The
        // blurred wallpaper stays put until then, so there is no blank frame
        // between the lock surface and the desktop.
        onFinished: LockService.finishUnlock()
    }

    Connections {
        target: LockService

        function onBuiltInActiveChanged(): void {
            if (!LockService.builtInActive)
                return;

            root.resetSurface();
            Qt.callLater(root.startIntro);
        }

        function onSecureChanged(): void {
            if (LockService.secure)
                root.focusPrompt();
        }

        function onRetryPendingChanged(): void {
            if (!LockService.retryPending && LockService.active)
                root.focusPrompt();
        }

        function onUnlockingChanged(): void {
            if (!LockService.unlocking || root.exitStarted)
                return;

            root.exitStarted = true;
            exitAnim.restart();
        }

        function onAuthenticatingChanged(): void {
            if (!LockService.authenticating && LockService.promptEnabled)
                root.focusPrompt();
        }
    }
}
