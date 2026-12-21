# Configuration

Ateria is configured from its settings panel. Most changes apply immediately and are saved to disk.

## Open the settings panel

1. Click the status area on the bar.
2. Open Quick Settings.
3. Click the gear button.

The panel has a search box, so you can jump straight to a setting by name.

## Settings pages

| Page | What you can change |
| --- | --- |
| Wallpaper & style | Wallpaper folder, selected file and audio visualizer. |
| Home screen | Desktop widgets and the placement grid. |
| Appearance | Light, dark, system or scheduled theme, motion and palette style. |
| Fonts | Interface, display, monospace and emoji font families. |
| Bar & workspaces | Bar layout and position, workspace labels, clock and taskbar behavior. |
| Idle & lock | Display timeout, lock timeout, suspend timeout and playback inhibition. |
| Calendar | Holidays, country code and holiday markers. |
| Media | Which players and browser media can appear in the media widget. |
| Screen recording | Frame rate, audio, output folder and start notifications. |
| Weather | Show or hide weather, location, units, forecast length and refresh interval. |
| Clipboard | Clipboard capture. |
| Notifications | Do not disturb and showing notifications on the lock screen. |

## Settings file

Settings are stored in:

```text
$XDG_CONFIG_HOME/ateria/settings.json
```

If `XDG_CONFIG_HOME` is not set, the path is `~/.config/ateria/settings.json`.

The shell writes the file atomically and creates a `.bak` copy when the file cannot be parsed or the schema changes. To reset everything, stop the shell, remove `settings.json`, and start it again. The defaults are written on the next launch.

> Prefer the settings panel. If you edit the JSON by hand, stop the shell first, otherwise the next save can overwrite your changes.

## Application presets

Ateria can manage configurations for Niri, Kitty, Foot and Fish. The presets keep personal changes in separate user-owned files.

```sh
./tools/ateria-config list
./tools/ateria-config status
./tools/ateria-config install niri
./tools/ateria-config update niri
./tools/ateria-config uninstall niri
```

Run the commands from the repository root. See [configs/README.md](../configs/README.md) for the full preset reference.

## Runtime data

| Path | Purpose |
| --- | --- |
| `~/.config/quickshell/default` | Symlink to the Ateria checkout. |
| `$XDG_CONFIG_HOME/ateria/settings.json` | Shell settings. |
| `~/.local/state/ateria/` | Matugen runtime configuration, preset state and backups. |
| `~/.local/share/ateria/calendar-events.json` | Personal calendar events. |
| `~/.local/share/ateria/qml/` | Installed native QML modules. |
| `~/.cache/ateria/` | Wallpaper and image caches, media artwork and the generated Cava configuration. |
| `~/.cache/quickshell/` | Quickshell's own runtime cache. |
| `~/.cache/ateria/clipboard/` | Clipboard history index and image entries. |
| `~/Movies/Screen Recordings/` | Default screen-recording output. |

## Environment variables

These are mainly useful for packaging and testing.

| Variable | Effect |
| --- | --- |
| `ATERIA_NATIVE_BUILD_DIR` | Use a different native build directory. |
| `ATERIA_NATIVE_QML_INSTALL_DIR` | Install the native QML modules somewhere else. |
| `ATERIA_SKIP_NATIVE_INSTALL=1` | Build the native modules without installing them. |
| `ATERIA_SKIP_NATIVE_BUILD=1` | Skip the native build and install step. |
| `ATERIA_WALLPAPER_JOB_TIMEOUT_MS` | Override the wallpaper job watchdog, mostly for tests. |

## Runtime environment

The Niri preset sources `ateria/ateria-env.sh` before starting Quickshell. The script sets jemalloc arena limits, selects the low-power VAAPI path when available, and limits GLVND to the compositor's GPU. See [configs/README.md](../configs/README.md#runtime-environment) for details and the `ATERIA_EGL_VENDOR` override.
