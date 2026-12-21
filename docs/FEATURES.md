# Features

## Bar and panels

- **Bar:** workspaces, windows, clock, date, weather, media, tray, notifications, network, Bluetooth, volume, battery and recording status. The bar can sit on the top or bottom edge and uses one of several layouts.
- **Quick settings:** Wi-Fi, Bluetooth, do not disturb, power saver, volume, brightness, media and screen recording. The settings panel opens from here.
- **Launcher:** fuzzy search over desktop entries. Results can be selected and opened from the keyboard.
- **Notifications:** notification daemon, history panel, transient toasts, do not disturb, and alerts for recording and session events.
- **System tray:** status notifier icons with their DBus menus.
- **OSD:** volume and brightness feedback.

## Desktop

- **Wallpaper:** folder gallery, display-sized image cache, video transcoding, shader transitions and a crossfade fallback.
- **Home screen widgets:** placeable desktop widgets on a snapped grid. Right-click the desktop to add or edit; drag to move, resize from the corner, or remove. Widgets may overlap and stack, and moving one raises it above the rest. Twelve widgets ship: clock, calendar, weather, media, resources, to-do, notes, timers, user card, image card, custom image and sticker. Layouts are stored per monitor.
- **Theming:** Material 3 color roles generated from the current wallpaper with Matugen. The generated colors are also used by the optional application presets.
- **Audio visualizer:** Cava bars on a click-through layer below the other surfaces.
- **Brightness:** internal panel control through `brightnessctl`, with a DDC/CI fallback through `ddcutil`.

## Calendar and weather

- **Calendar:** month grid, personal events, public holidays and Google-style date markers.
- **Weather:** current conditions and forecast from Open-Meteo. The location can be set explicitly or detected from the IP address.

## Clipboard

- **History:** stores clipboard entries with `cliphist`. Entries can be searched, copied and cleared.

## Lock screen and session

- **Lock screen:** PAM authentication, wallpaper backdrop, expressive clock, fail-closed compositor lock and a recovery guardian.
- **Session:** idle display-off, lock and suspend policy. Suspend is gated so it cannot run without the lock path being available.

## Settings and services

- **Settings:** schema-driven settings store with typed access from QML. The settings panel is generated from the same schemas.
- **Services:** audio, network, Bluetooth, media, weather, wallpaper, clipboard and session control.
- **Native modules:** C++/Qt modules for search, wallpaper processing, network, Bluetooth and Niri integration.

## Where to go next

- [Configuration](CONFIGURATION.md) for the settings panel and runtime files.
- [Architecture](ARCHITECTURE.md) for how the features are wired together.
