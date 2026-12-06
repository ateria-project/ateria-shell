pragma Singleton

import QtQuick
import Quickshell
import qs.src.services.audio
import qs.src.services.brightness
import qs.src.services.workspace
import qs.src.app

/*
 * Owns the short-lived on-screen display state. The overlay only observes this
 * singleton; incoming hardware events update it and restart the hide timer so
 * rapid key presses coalesce into one visible surface.
 *
 * Audio changes are detected from AudioService. Brightness has no reliable
 * change signal while Quick Settings is closed, so the IPC handlers call into
 * this service to perform the change and publish the result.
 */
Singleton {
    id: root

    enum Kind {
        None,
        Volume,
        Brightness,
        Microphone
    }

    property int kind: OsdService.None
    property real value: 0
    property bool muted: false
    property bool visible: false
    property var targetScreen: null

    property int hideDelay: 1500
    // Ignore the values that services publish while the shell starts up.
    property int startupGuard: 1500
    property bool _ready: false

    readonly property string title: {
        switch (root.kind) {
        case OsdService.Volume:
            return qsTr("Volume");
        case OsdService.Brightness:
            return qsTr("Brightness");
        case OsdService.Microphone:
            return qsTr("Microphone");
        default:
            return "";
        }
    }
    readonly property string valueText: {
        switch (root.kind) {
        case OsdService.Volume:
            return root.muted ? qsTr("Muted") : Math.round(root.value * 100) + "%";
        case OsdService.Brightness:
            return Math.round(root.value * 100) + "%";
        case OsdService.Microphone:
            return root.muted ? qsTr("Muted") : qsTr("On");
        default:
            return "";
        }
    }
    readonly property string iconName: {
        switch (root.kind) {
        case OsdService.Volume:
            if (root.muted || root.value <= 0.001)
                return "volume_off";
            return "volume_up";
        case OsdService.Brightness:
            if (root.value <= 0.33)
                return "brightness_low";
            return root.value <= 0.66 ? "brightness_medium" : "brightness_high";
        case OsdService.Microphone:
            return root.muted ? "mic_off" : "mic";
        default:
            return "";
        }
    }

    function clamp(value: real, minimum: real, maximum: real): real {
        return Math.max(minimum, Math.min(maximum, value));
    }

    function currentScreen(): var {
        return SurfaceController.preferredScreen(WorkspaceService.focusedOutputName);
    }

    function present(kind: int, value: real, muted: bool) {
        root.kind = kind;
        root.value = root.clamp(value, 0, 1);
        root.muted = muted;
        root.targetScreen = root.currentScreen();
        root.visible = true;
        hideTimer.restart();
    }

    function showVolume() {
        if (!root._ready || !AudioService.outputReady)
            return;
        // Quick Settings already shows the value while its slider is in use.
        if (SurfaceController.quickSettingsOpen)
            return;

        const muted = AudioService.outputMuted;
        root.present(OsdService.Volume, muted ? 0 : AudioService.outputVolume, muted);
    }

    function showMicrophone() {
        if (!root._ready || !AudioService.inputReady)
            return;

        const muted = AudioService.inputMuted;
        root.present(OsdService.Microphone, muted ? 0 : 1, muted);
    }

    function showBrightness(display) {
        if (display === null || display === undefined)
            return;

        root.present(OsdService.Brightness, display.brightness, false);
    }

    // Brightness keys go through the shell so the hardware value and the OSD
    // stay in sync. Prefer the focused output, but fall back to an available
    // primary panel when the focused display cannot be controlled.
    function brightnessDisplay(): var {
        const focused = BrightnessService.displayForScreen(root.currentScreen());
        if (focused !== null && focused !== undefined && focused.available)
            return focused;

        const primary = BrightnessService.primaryDisplay;
        if (primary !== null && primary !== undefined && primary.available)
            return primary;

        return BrightnessService.displays.find(display => display.available) ?? null;
    }

    function changeBrightness(delta: real): bool {
        const display = root.brightnessDisplay();
        if (display === null)
            return false;

        if (!BrightnessService.changeBrightness(display.id, delta))
            return false;

        root.showBrightness(BrightnessService.displayById(display.id) ?? display);
        return true;
    }

    function increaseBrightness(): bool {
        return root.changeBrightness(BrightnessService.brightnessStep);
    }

    function decreaseBrightness(): bool {
        return root.changeBrightness(-BrightnessService.brightnessStep);
    }

    Connections {
        target: AudioService

        function onOutputVolumeChanged() {
            root.showVolume();
        }

        function onOutputMutedChanged() {
            root.showVolume();
        }

        function onInputMutedChanged() {
            root.showMicrophone();
        }
    }

    Timer {
        id: hideTimer

        interval: root.hideDelay
        repeat: false
        onTriggered: root.visible = false
    }

    Timer {
        interval: root.startupGuard
        running: true
        repeat: false
        onTriggered: root._ready = true
    }
}
