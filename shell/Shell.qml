import QtQuick
import Quickshell
import Quickshell.Io
import qs.features.bar
import qs.features.bluetooth
import qs.features.calendar
import qs.features.clipboard
import qs.features.launcher
import qs.features.lock
import qs.features.notifications
import qs.features.osd
import qs.features.quicksettings
import qs.features.settings
import qs.features.wallpaper
import qs.features.weather
import qs.platform.bluetooth
import qs.platform.clipboard
import qs.platform.notifications
import qs.platform.network
import qs.platform.osd
import qs.platform.screenrecording
import qs.platform.session
import qs.platform.settings
import qs.platform.weather
import qs.platform.theme
import qs.platform.workspace
import qs.shell

Scope {
    id: root

    readonly property var ipcFallbackScreen: SurfaceController.preferredScreen(WorkspaceService.focusedOutputName)

    // Applies the configured interface and emoji fonts, then keeps them in
    // sync while the settings panel is open.
    FontService {}

    component DeferredPanelLoader: LazyLoader {
        id: panelLoader

        required property bool requested
        property bool retained: false
        property bool presented: false

        active: panelLoader.retained

        function presentAfterConstruction(): void {
            Qt.callLater(() => {
                if (panelLoader.requested && panelLoader.retained)
                    panelLoader.presented = true;
            });
        }

        Component.onCompleted: {
            if (panelLoader.requested) {
                panelLoader.retained = true;
                panelLoader.presentAfterConstruction();
            }
        }
        onRequestedChanged: {
            if (panelLoader.requested) {
                const constructing = !panelLoader.retained;
                panelLoader.retained = true;
                if (constructing)
                    panelLoader.presentAfterConstruction();
                else
                    panelLoader.presented = true;
            } else {
                const wasPresented = panelLoader.presented;
                panelLoader.presented = false;
                // A request can be cancelled before the deferred presentation
                // callback runs. In that case no exit transition (and thus no
                // fullyClosed signal) will occur, so release the panel here.
                if (!wasPresented || panelLoader.item === null)
                    panelLoader.retained = false;
            }
        }

        Connections {
            target: panelLoader.item
            ignoreUnknownSignals: true

            function onFullyClosed(): void {
                // Do not destroy the panel from inside its animation-finished
                // signal stack. Deferring one event-loop turn lets Qt finish
                // settling the animation driver cleanly.
                Qt.callLater(() => {
                    if (!panelLoader.requested)
                        panelLoader.retained = false;
                });
            }
        }
    }

    Component.onCompleted: {
        SettingsBootstrap.initialize();
        SessionService.initialize();
        WallpaperController.initialize();
        NotificationService.initialize();
        BluetoothService.initialize();
        NetworkService.initialize();
        ClipboardService.initialize();
    }

    Variants {
        model: Quickshell.screens

        Wallpaper {
            required property var modelData

            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        VisualizerSurface {
            required property var modelData

            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        Bar {
            id: bar

            required property var modelData

            screen: bar.modelData
        }
    }

    // Always instantiated so the first hardware key press has no startup cost.
    // The window itself stays unmounted until the service asks for it.
    Osd {}

    // The session lock surface is created only while the compositor lock is
    // active; instantiating the object keeps the Wayland protocol handler warm.
    LockScreen {}

    DeferredPanelLoader {
        id: quickSettingsLoader
        requested: SurfaceController.quickSettingsOpen

        QuickSettingsPanel {
            open: quickSettingsLoader.presented
        }
    }

    DeferredPanelLoader {
        id: calendarLoader
        requested: SurfaceController.calendarOpen

        CalendarPanel {
            open: calendarLoader.presented
        }
    }

    DeferredPanelLoader {
        id: weatherLoader
        requested: SurfaceController.weatherOpen

        WeatherPanel {
            open: weatherLoader.presented
        }
    }

    DeferredPanelLoader {
        id: notificationPanelLoader
        requested: SurfaceController.notificationPanelOpen

        NotificationPanel {
            open: notificationPanelLoader.presented
        }
    }

    DeferredPanelLoader {
        id: launcherLoader
        requested: SurfaceController.launcherOpen

        LauncherPanel {
            open: launcherLoader.presented
        }
    }

    DeferredPanelLoader {
        id: clipboardLoader
        requested: SurfaceController.clipboardOpen

        ClipboardPanel {
            open: clipboardLoader.presented
        }
    }

    DeferredPanelLoader {
        id: settingsLoader
        requested: SurfaceController.settingsOpen

        SettingsPanel {
            open: settingsLoader.presented
        }
    }

    DeferredPanelLoader {
        id: wallpaperSwitcherLoader
        requested: SurfaceController.wallpaperSwitcherOpen

        WallpaperSwitcherPanel {
            open: wallpaperSwitcherLoader.presented
        }
    }

    DeferredPanelLoader {
        id: notificationOverlayLoader
        requested: NotificationOverlayController.visibleRequested && !SurfaceController.notificationPanelOpen

        NotificationOverlay {
            open: notificationOverlayLoader.presented
        }
    }

    DeferredPanelLoader {
        id: bluetoothPairingOverlayLoader
        requested: BluetoothService.hasPairingRequest && !BluetoothPairingController.useInlinePrompt

        BluetoothPairingOverlay {
            open: bluetoothPairingOverlayLoader.presented
        }
    }

    // IPC entry points must remain available while their heavier panels are
    // unloaded. Bar buttons call SurfaceController directly.
    IpcHandler {
        target: "osd"

        function brightnessUp(): void {
            OsdService.increaseBrightness();
        }

        function brightnessDown(): void {
            OsdService.decreaseBrightness();
        }
    }

    IpcHandler {
        target: "session"

        function lock(): void {
            SessionService.lock();
        }

        function suspend(): void {
            SessionService.suspend();
        }

        function isLocked(): bool {
            return SessionService.locked;
        }

        function status(): string {
            return JSON.stringify({
                phase: LockService.phase,
                active: LockService.active,
                secure: LockService.secure,
                ready: LockService.ready,
                fallback: LockService.fallbackAvailable,
                guardianLoaded: LockService.guardianLoaded,
                guardianError: LockService.guardianError
            });
        }
    }

    IpcHandler {
        target: "launcher"

        function open(): void {
            SurfaceController.openLauncher(root.ipcFallbackScreen);
        }

        function close(): void {
            SurfaceController.closeLauncher();
        }

        function toggle(): void {
            SurfaceController.toggleLauncher(root.ipcFallbackScreen);
        }
    }

    IpcHandler {
        target: "clipboard"

        function open(): void {
            SurfaceController.openClipboard(root.ipcFallbackScreen);
        }

        function close(): void {
            SurfaceController.closeClipboard();
        }

        function toggle(): void {
            SurfaceController.toggleClipboard(root.ipcFallbackScreen);
        }

        function clear(): void {
            ClipboardService.clear();
        }
    }

    IpcHandler {
        target: "settings"

        function open(): void {
            SurfaceController.openSettings(root.ipcFallbackScreen);
        }

        function close(): void {
            SurfaceController.closeSettings();
        }

        function toggle(): void {
            SurfaceController.toggleSettings(root.ipcFallbackScreen);
        }
    }

    IpcHandler {
        target: "recording"

        function toggle(): void {
            ScreenRecorderService.toggle();
        }

        function start(): void {
            ScreenRecorderService.start();
        }

        function stop(): void {
            ScreenRecorderService.stop();
        }
    }

    IpcHandler {
        target: "weather"

        function open(): void {
            SurfaceController.openWeather(root.ipcFallbackScreen);
        }

        function close(): void {
            SurfaceController.closeWeather();
        }

        function toggle(): void {
            SurfaceController.toggleWeather(root.ipcFallbackScreen);
        }

        function selectDay(index: int): void {
            WeatherService.selectDay(index);
        }
    }

    IpcHandler {
        target: "wallpaper"

        function open(): void {
            SurfaceController.openWallpaperSwitcher(root.ipcFallbackScreen);
        }

        function close(): void {
            SurfaceController.closeWallpaperSwitcher();
        }

        function toggle(): void {
            SurfaceController.toggleWallpaperSwitcher(root.ipcFallbackScreen);
        }
    }
}
