import QtQuick
import Quickshell
import qs.src.app
import qs.src.core.settings
import qs.src.services.audio
import qs.src.services.brightness
import qs.src.services.font
import qs.src.services.home
import qs.src.services.clipboard
import qs.src.services.screenrecording
import qs.src.services.session
import qs.src.services.wallpaper
import qs.src.services.weather
import qs.src.services.bluetooth
import qs.src.services.media
import qs.src.services.network
import qs.src.services.notifications
import qs.src.services.power
import qs.src.services.theme
import qs.src.services.workspace

// Explicit boot sequence. Settings load first, services start once, and the UI
// mounts only after the core is ready.
Scope {
    id: app

    property bool servicesStarted: false

    Component.onCompleted: {
        SettingsStore.registerAll();
        SettingsStore.load();
    }

    function startServices() {
        if (app.servicesStarted)
            return;
        app.servicesStarted = true;

        ThemeService.refreshSchedule();
        WorkspaceService.initialize();
        AudioService.initialize();
        BrightnessService.initialize();
        ClipboardService.initialize();
        ScreenRecorderService.initialize();
        WeatherService.initialize();
        FontService.initialize();
        SessionService.initialize();
        WallpaperService.initialize();
        HomeService.initialize();
        MatugenService.initialize();
        BluetoothService.initialize();
        NetworkService.initialize();
        NotificationService.initialize();
        MediaService.initialize();
        PowerService.initialize();
    }

    Connections {
        target: SettingsStore
        function onReadyChanged() {
            if (SettingsStore.ready)
                app.startServices();
        }
    }

    Loader {
        active: SettingsStore.ready
        sourceComponent: ShellUi {}
    }
}
