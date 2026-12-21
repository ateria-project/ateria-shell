# Ateria Shell — Architecture

Ateria Shell is a Material 3 desktop shell for Niri, written in QML on top of
Quickshell with a small set of native Qt 6 modules. This document describes the
current implementation.

## 1. Dependency direction

```
features/  →  services/  →  core/ + native/
design/    ←  features/
```

- `src/features/` owns windows, panels, widgets and interaction.
- `src/services/` owns state, process control and native-facing APIs.
- `src/core/` contains the settings store and pure schema helpers.
- `src/design/` contains shared tokens and Material 3 components.
- `native/` contains compiled QML modules and helpers.

Services must not import features or the design system. Features must not import
`QtQuick.Controls` directly; they use `QtQuick.Templates` or the components in
`src/design/components/`. `scripts/check-layering.sh` enforces these rules.

## 2. Entry points

`shell.qml` is the Quickshell entry point:

1. `RuntimeGate` runs `tools/ateria-runtime check`.
2. If the tuned EGL/allocator environment is missing, the helper relaunches the
   shell once.
3. `App` is created only when the runtime check settles. A timeout fails open so
   a broken helper cannot leave a blank shell.

`src/app/App.qml` owns boot order:

1. Register schemas and load settings.
2. Initialize services once after `SettingsStore.ready`.
3. Mount `ShellUi` in a `Loader`.

Services do not rely on hidden `Component.onCompleted` ordering.

## 3. Source layout

```text
shell.qml
src/
  app/          App, RuntimeGate, ShellUi, SurfaceController, Ipc, DeferredPanelLoader
  core/         settings store and schema validation
  design/       Theme, Typography, Motion, Metrics, M3 components
  features/     bar, launcher, panels, notifications, lock, wallpaper, OSD
  schemas/      pure settings definitions: appearance, bar, calendar, clipboard,
                home, launcher, media, notifications, screenrecording, session,
                typography, wallpaper, weather
  services/     audio, appicons, bar, bluetooth, brightness, clipboard, distro,
                font, launcher, media, network, notifications, osd, power,
                screenrecording, session, theme, wallpaper, weather, workspace
native/         audio, bluetooth, clipboard, files, fonts, icons, network, niri, search, session, wallpaper
configs/        managed Niri/Kitty/Foot/Fish presets
matugen/        palette templates
assets/         bundled wallpaper, weather art, PAM stack
tools/          launch, build, runtime, PAM and preset helpers
install.sh      interactive installer for packages, presets, lock screen and linking
tests/          QML unit tests plus shell/native tests
docs/           architecture and performance notes
```

## 4. Surfaces and lifecycle

`SurfaceController` is the single source of truth for which surface is open and
which screen owns it. Panels are hosted by `DeferredPanelLoader`, which mounts a
surface on first request and releases it after the close animation.

`TransientPanelWindow` combines a `PanelWindow` with `SurfaceLifecycle`:

- `open` is requested state;
- `mounted` controls window visibility independently;
- `entering`/`exiting` and a generation counter prevent stale animation
  callbacks from changing state;
- `completeTransition(generation)` finishes the current transition.

`PresentationLayer` separates visual transforms from layout. `SlideTransition`
and `ScaleFadeTransition` animate it without resizing the layer surface.

Resident surfaces are the wallpaper and visualizer (one per screen), the home
screen widget layer (one per screen), the bar (one per screen), OSD, lock
surface and IPC. Quick Settings, launcher, calendar, clipboard, weather,
wallpaper switcher, settings, notification panel/overlay and the Bluetooth
pairing overlay are deferred.

## 5. Settings

Settings are schema-driven:

- `src/schemas/*.js` declare keys, types, defaults, ranges, labels and order.
- `SettingsStore` creates one `SettingsKey` per definition.
- Bindings call `SettingsStore.value(namespace, key)` and depend only on that
  key.
- Writes are validated, coalesced and saved atomically.
- Unknown namespaces are preserved when the settings file is rewritten.

The settings UI in `src/features/settings/` discovers definitions at runtime, so
adding a setting normally requires only a schema entry. The store supports
`bool`, `int`, `real`, `string`, `enum`, `list`, `map` and `object` values.

## 6. Services

| Service | Responsibility |
| --- | --- |
| `AppIconResolver` | Asynchronous desktop-entry/icon lookup. |
| `AudioService` | PipeWire output devices, volume and mute. |
| `BarSettings` | Typed view of the bar schema. |
| `BluetoothService` | BlueZ adapter/device state and pairing agent. |
| `BrightnessService` | `brightnessctl`, `ddcutil` fallback and debounced writes. |
| `ClipboardService` | Native clipboard capture, history, search and copy. |
| `DistroInfo` | `/etc/os-release` identity. |
| `FontService` | Applies configured interface/monospace fonts. |
| `HomeService` | Desktop widget instances, per-screen placement and edit state. |
| `ResourceUsage` | Polled CPU, memory, swap and disk usage for widgets. |
| `NotesService` / `TodoService` | Persistent notes and tasks in the ateria data folder. |
| `TimerService` | Pomodoro, stopwatch and countdown state, persisted by wall-clock anchors. |
| `LauncherSettings` / native search | Desktop-entry index and usage ranking. |
| `MediaService` / `MprisService` | Active MPRIS player, transport and filters. |
| `MediaPalette` | Local artwork palette and bounded HTTPS artwork download. |
| `CalendarHolidayService` | Nager.Date public holidays, country resolution and cache. |
| `CalendarLocalEvents` | Personal all-day/timed events stored locally. |
| `NetworkService` | Native NetworkManager/Wi-Fi facade. |
| `NotificationService` | Notification server, tracked history, DND, shell alerts. |
| `OsdService` | Volume/brightness/microphone OSD state. |
| `PowerService` | UPower battery and power profiles. |
| `ScreenRecorderService` | `gpu-screen-recorder` lifecycle and alerts. |
| `SessionService` / `LockService` | Idle policy, fail-closed lock, suspend gating. |
| `ThemeService` / `MatugenService` | Material roles, mode scheduling, palette cache. |
| `WallpaperService` | Folder discovery, selection, native cache and transitions. |
| `WeatherService` | Open-Meteo forecast and location resolution. |
| `WorkspaceService` | Niri workspace/window normalization and focus commands. |

Process-based services supervise their child processes, use explicit timeouts,
and avoid shell command construction. The Cava and wallpaper services also
coalesce rapid config changes and recover from transient failures.

## 7. Native modules

| Module | Used for |
| --- | --- |
| `Ateria.Audio` | Cava spectrum frame parsing. |
| `Ateria.Bluetooth` | BlueZ adapter/device operations and pairing. |
| `Ateria.Clipboard` | Native clipboard capture, history store and image thumbnails. |
| `Ateria.Files` | Native directory creation and file removal for services. |
| `Ateria.Fonts` | Font enumeration and application. |
| `Ateria.Icons` | Asynchronous fallback icon directory search. |
| `Ateria.Network` | NetworkManager/Wi-Fi operations. |
| `Ateria.Niri` | Niri IPC transport and event normalization. |
| `Ateria.Search` | Launcher search model and ranking. |
| `Ateria.Session` | logind, PAM, lock guardian and session state. |
| `Ateria.Wallpaper` | Cache manifest, image scaling, transcoding and scan planning. |

Native code is built with CMake into `.build/native`, then installed user-locally
under `~/.local/share/ateria/qml` by `tools/ateria-native-modules`.

## 8. IPC

`src/app/Ipc.qml` exposes thin handlers for OSD, launcher, Quick Settings,
notifications, clipboard, weather, recording, theme, wallpaper, network,
Bluetooth, session and settings. Handlers delegate to services and
`SurfaceController`; they do not contain UI logic.

## 9. Testing

```sh
sh tests/run.sh
ctest --test-dir .build/native --output-on-failure
sh scripts/check-layering.sh
sh tests/test_ateria_env.sh
sh tests/test_ateria_runtime.sh
sh tests/test_lock_guardian.sh
sh tests/test_config_manager.sh
```

QML tests cover pure formatting, schema validation, source/media normalization,
Cava preset generation and surface lifecycle. Native tests cover the Wi-Fi,
wallpaper and session boundaries. See [`PERFORMANCE.md`](PERFORMANCE.md) for the
memory benchmark.
