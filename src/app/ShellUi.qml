import QtQuick
import Quickshell
import qs.src.features.bar
import qs.src.features.bluetooth
import qs.src.features.calendar
import qs.src.features.clipboard
import qs.src.features.weather
import qs.src.features.home
import qs.src.features.launcher
import qs.src.features.lock
import qs.src.features.wallpaper
import qs.src.features.notifications
import qs.src.features.osd
import qs.src.features.quicksettings
import qs.src.features.settings
import qs.src.services.bluetooth
import qs.src.services.home

// The visible shell: one bar per screen plus the surfaces that can be opened.
// Heavy panels are deferred until first requested and released after their
// close animation. The OSD, lock surface and IPC stay resident.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        WallpaperSurface {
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
        model: HomeService.enabled ? Quickshell.screens : []

        HomeWidgetsSurface {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }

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
        requested: SurfaceController.notificationsOpen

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
        requested: SurfaceController.wallpaperOpen

        WallpaperSwitcherPanel {
            open: wallpaperSwitcherLoader.presented
        }
    }

    DeferredPanelLoader {
        id: notificationOverlayLoader
        requested: NotificationOverlayController.visibleRequested
            && !SurfaceController.notificationsOpen

        NotificationOverlay {
            open: notificationOverlayLoader.presented
        }
    }

    DeferredPanelLoader {
        id: bluetoothPairingOverlayLoader
        requested: BluetoothService.hasPairingRequest
            && !BluetoothPairingController.useInlinePrompt

        BluetoothPairingOverlay {
            open: bluetoothPairingOverlayLoader.presented
        }
    }

    Osd {}
    LockScreen {}
    Ipc {}
}
