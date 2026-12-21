import QtQuick
import Quickshell
import Quickshell.Io
import qs.src.app
import qs.src.design
import qs.src.services.audio
import qs.src.services.brightness
import qs.src.services.calendar
import qs.src.services.clipboard
import qs.src.services.notifications
import qs.src.services.network
import qs.src.services.osd
import qs.src.services.home
import qs.src.services.screenrecording
import qs.src.services.session
import qs.src.services.theme
import Ateria.Session
import qs.src.services.wallpaper
import qs.src.services.weather
import qs.src.services.workspace

// Stable IPC surface. Keep these functions thin: they delegate to services
// and the surface controller.
Scope {
    id: root

    readonly property var screen: SurfaceController.preferredScreen(
        WorkspaceService.focusedOutputName)

    IpcHandler {
        target: "osd"
        function volumeUp(): void { AudioService.increaseOutputVolume(); }
        function volumeDown(): void { AudioService.decreaseOutputVolume(); }
        function mute(): void { AudioService.toggleOutputMute(); }
        function brightnessUp(): void { OsdService.increaseBrightness(); }
        function brightnessDown(): void { OsdService.decreaseBrightness(); }
    }

    IpcHandler {
        target: "launcher"
        function open(): void { SurfaceController.open("launcher", root.screen); }
        function close(): void { SurfaceController.close("launcher"); }
        function toggle(): void { SurfaceController.toggle("launcher", root.screen); }
    }

    IpcHandler {
        target: "calendar"
        function open(): void { SurfaceController.open("calendar", root.screen); }
        function close(): void { SurfaceController.close("calendar"); }
        function toggle(): void { SurfaceController.toggle("calendar", root.screen); }
        function addEvent(title: string, date: string, time: string): bool {
            const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(date ?? ""));
            if (!match)
                return false;
            return CalendarLocalEvents.addEvent(title,
                new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3])),
                time);
        }
        function removeEvent(id: string): bool { return CalendarLocalEvents.removeEvent(id); }
        function status(): string {
            return JSON.stringify({
                country: CalendarHolidayService.effectiveCountryCode,
                year: CalendarHolidayService.loadedYear,
                loading: CalendarHolidayService.loading,
                count: CalendarHolidayService.holidays.length,
                events: CalendarLocalEvents.events.length,
                eventsReady: CalendarLocalEvents.loaded,
                error: CalendarHolidayService.lastError
            });
        }
    }

    IpcHandler {
        target: "quicksettings"
        function open(): void { SurfaceController.open("quicksettings", root.screen); }
        function close(): void { SurfaceController.close("quicksettings"); }
        function toggle(): void { SurfaceController.toggle("quicksettings", root.screen); }
    }

    IpcHandler {
        target: "notifications"
        function open(): void { SurfaceController.open("notifications", root.screen); }
        function close(): void { SurfaceController.close("notifications"); }
        function toggle(): void { SurfaceController.toggle("notifications", root.screen); }
        function toggleDnd(): void { NotificationService.toggleDoNotDisturb(); }
    }

    IpcHandler {
        target: "clipboard"
        function open(): void { SurfaceController.open("clipboard", root.screen); }
        function close(): void { SurfaceController.close("clipboard"); }
        function toggle(): void { SurfaceController.toggle("clipboard", root.screen); }
        function clear(): void { ClipboardService.clear(); }
        function status(): string {
            return JSON.stringify({
                available: ClipboardService.available,
                capturing: ClipboardService.capturing,
                count: ClipboardService.entries.length,
                error: ClipboardService.lastError
            });
        }
    }

    IpcHandler {
        target: "weather"
        function open(): void { SurfaceController.open("weather", root.screen); }
        function close(): void { SurfaceController.close("weather"); }
        function toggle(): void { SurfaceController.toggle("weather", root.screen); }
        function status(): string {
            return JSON.stringify({
                enabled: WeatherService.enabled,
                loading: WeatherService.loading,
                hasData: WeatherService.hasData,
                location: WeatherService.resolvedLocation,
                temperature: WeatherService.temperature,
                days: WeatherService.dailyForecast.length,
                error: WeatherService.lastError
            });
        }
    }

    IpcHandler {
        target: "recording"
        function toggle(): void {
            ScreenRecorderService.toggle(root.screen ? String(root.screen.name ?? "") : "");
        }
        function start(): void {
            ScreenRecorderService.start(root.screen ? String(root.screen.name ?? "") : "");
        }
        function stop(): void { ScreenRecorderService.stop(); }
        function status(): string {
            return JSON.stringify({
                recording: ScreenRecorderService.recording,
                starting: ScreenRecorderService.starting,
                stopping: ScreenRecorderService.stopping,
                elapsed: ScreenRecorderService.elapsedText,
                path: ScreenRecorderService.outputPath,
                error: ScreenRecorderService.lastError
            });
        }
    }

    IpcHandler {
        target: "theme"
        function status(): string {
            return JSON.stringify({
                busy: MatugenService.busy,
                source: MatugenService.source,
                error: MatugenService.lastError,
                mode: ThemeService.mode,
                darkMode: ThemeService.darkMode,
                lightPrimary: String(ThemeService.lightRoles.primary ?? ""),
                darkPrimary: String(ThemeService.darkRoles.primary ?? ""),
                onSurface: String(Theme.colors.onSurface),
                barSurface: String(Theme.barSurface),
                font: String(Typography.family),
                displayFont: String(Typography.displayFamily)
            });
        }
    }

    IpcHandler {
        target: "wallpaper"
        function open(): void { SurfaceController.open("wallpaper", root.screen); }
        function close(): void { SurfaceController.close("wallpaper"); }
        function toggle(): void { SurfaceController.toggle("wallpaper", root.screen); }
        function select(path: string): bool { return WallpaperService.select(path); }
        function status(): string {
            return JSON.stringify({
                folder: WallpaperService.folder,
                count: WallpaperService.wallpapers.count,
                source: String(WallpaperService.source),
                selected: WallpaperService.selectedFile,
                video: WallpaperService.isVideo,
                playback: String(WallpaperService.playbackSource()),
                busy: WallpaperService.busy
            });
        }
    }

    IpcHandler {
        target: "network"
        function toggle(): void { NetworkService.toggle(); }
        function scan(): void { NetworkService.requestScan(); }
        function status(): string {
            return JSON.stringify({
                available: NetworkService.available,
                enabled: NetworkService.enabled,
                connected: NetworkService.connected,
                ssid: NetworkService.ssid,
                strength: NetworkService.strength,
                error: NetworkService.lastError
            });
        }
    }

    IpcHandler {
        target: "brightness"
        function up(): void { BrightnessService.increase(); }
        function down(): void { BrightnessService.decrease(); }
        function refresh(): void { BrightnessService.refresh(); }
        function status(): string {
            return JSON.stringify({
                available: BrightnessService.available,
                percent: Math.round(BrightnessService.percent * 100),
                device: BrightnessService.device,
                error: BrightnessService.lastError
            });
        }
    }

    IpcHandler {
        target: "session"
        function lock(): void { SessionService.lock(); }
        function suspend(): void { SessionService.suspend(); }
        function isLocked(): bool { return SessionService.locked; }
        function status(): string {
            return JSON.stringify({
                phase: LockService.phaseName,
                active: LockService.active,
                secure: LockService.secure,
                ready: LockService.ready,
                user: LockService.userName,
                logind: SessionMonitor.available,
                lockedHint: SessionMonitor.lockedHint,
                guardian: LockService.guardianLoaded,
                guardianError: LockService.guardianError,
                error: LockService.error,
                notice: LockService.notice
            });
        }
    }

    IpcHandler {
        target: "home"
        function edit(): void { HomeService.beginEdit(WorkspaceService.focusedOutputName); }
        function done(): void { HomeService.endEdit(); }
        function toggle(): void {
            if (HomeService.editingScreen === WorkspaceService.focusedOutputName)
                HomeService.endEdit();
            else
                HomeService.beginEdit(WorkspaceService.focusedOutputName);
        }
        function reset(): void { HomeService.resetScreen(WorkspaceService.focusedOutputName); }
        function resetAll(): void { HomeService.clearAll(); }
        function add(type: string): bool { return HomeService.requestAdd(type, WorkspaceService.focusedOutputName); }
        function configure(id: string, key: string, value: string): bool { return HomeService.setWidgetConfig(id, key, value); }
        function unconfigure(id: string, key: string): bool { return HomeService.clearWidgetConfig(id, key); }
        function remove(id: string): bool { return HomeService.removeWidget(id); }
        function setSnap(columns: int): bool { return HomeService.setSnapColumns(columns); }
        function setCardStyle(style: string): bool { return HomeService.setCardStyle(style); }
        function setCardOpacity(opacity: real): bool { return HomeService.setCardOpacity(opacity); }
        function status(): string {
            return JSON.stringify({
                editing: HomeService.editingScreen,
                enabled: HomeService.enabled,
                columns: HomeService.gridColumns,
                count: HomeService.widgets.length,
                widgets: HomeService.widgets.map(widget => ({
                    id: widget.id,
                    type: widget.type,
                    screen: widget.screen,
                    x: widget.x,
                    y: widget.y,
                    w: widget.w,
                    h: widget.h
                }))
            });
        }
    }

    IpcHandler {
        target: "settings"
        function open(): void { SurfaceController.open("settings", root.screen); }
        function close(): void { SurfaceController.close("settings"); }
        function toggle(): void { SurfaceController.toggle("settings", root.screen); }
    }
}
