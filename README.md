# Ateria Shell

A Material 3 desktop shell for [Niri](https://github.com/YaLTeR/niri), built with QML and native Qt 6 modules on top of [Quickshell](https://quickshell.org/).
</br>

<table width="100%">
  <tr>
    <td width="50%"><a href="docs/showcase/calendar.webp"><img src="docs/showcase/calendar.webp" width="100%" alt="Calendar panel with events" /></a></td>
    <td width="50%"><a href="docs/showcase/launcher.webp"><img src="docs/showcase/launcher.webp" width="100%" alt="Application launcher" /></a></td>
  </tr>
  <tr>
    <td width="50%"><a href="docs/showcase/wallpaper.webp"><img src="docs/showcase/wallpaper.webp" width="100%" alt="Wallpaper with audio visualizer" /></a></td>
    <td width="50%"><a href="docs/showcase/quick-settings.webp"><img src="docs/showcase/quick-settings.webp" width="100%" alt="Quick settings panel" /></a></td>
  </tr>
</table>

---

## Dependencies

```sh
sudo pacman -S --needed \
  quickshell qt6-base qt6-declarative qt6-multimedia qt6-wayland \
  cmake ninja gcc pkgconf \
  networkmanager libnm bluez bluez-utils \
  pipewire wireplumber upower \
  niri matugen python libnotify ffmpeg \
  cliphist wl-clipboard brightnessctl ddcutil gpu-screen-recorder cava \
  ttf-material-symbols-variable ttf-google-sans ttf-google-sans-code-vf
```

---

## Install

Ateria is normally loaded as Quickshell's `default` configuration:

```sh
# Clone the repo
git clone https://github.com/ateria-project/ateria-shell.git ~/Projects/ateria-shell
cd ~/Projects/ateria-shell

# Link this checkout as Quickshell's default configuration
mkdir -p ~/.config/quickshell
ln -sfn "$PWD" ~/.config/quickshell/default

# Build the native modules and start Ateria
./tools/ateria-shell
```

`tools/ateria-shell` builds the native modules, installs them under
`~/.local/share/ateria/qml`, and launches the shell.

### Application presets

Ateria can manage matching Niri, Kitty, Foot and Fish presets:

```sh
./tools/ateria-config list
./tools/ateria-config install niri
./tools/ateria-config install kitty
./tools/ateria-config install foot
./tools/ateria-config install fish
```

Presets keep personal changes in separate user-owned files. See [configs/README.md](configs/README.md) for backups, updates and uninstall rules.

### Lock screen PAM

The lock screen uses a dedicated PAM stack. For a real session lock, install it
root-owned:

```sh
./tools/ateria-pam install
./tools/ateria-pam status
```

Without it, the shell falls back to the development copy under
`assets/pam.d/ateria-lock`.

### Start on login

The Niri preset starts Ateria at login. For a custom Niri config, add:

```kdl
spawn-at-startup "sh" "-lc" ". ~/.config/niri/ateria/ateria-env.sh && exec qs"
```

---

## Features

- **Bar** — layout presets, launcher, wallpaper picker, workspaces/windows, clock/date, weather, media, tray, notifications, network, Bluetooth, volume, battery and recording status.
- **Quick settings** — Wi-Fi, Bluetooth, do-not-disturb, power saver, volume, brightness, media, screen recording.
- **Launcher** — native fuzzy search model over desktop entries with keyboard navigation.
- **Notifications** — tracked server, history panel, transient toasts, DND, and shell alerts for recording/session events.
- **Calendar** — month grid, personal events, public holidays, Google-style date markers.
- **Weather** — Open-Meteo forecast, explicit location or opt-in IP location, current conditions and forecast.
- **Clipboard** — `cliphist` history with supervised capture, search, copy and clear.
- **Lock screen** — fail-closed compositor lock, PAM authentication, wallpaper backdrop, expressive clock, guardian recovery.
- **Session** — idle display-off/lock/suspend policy with fail-closed suspend gating.
- **Wallpaper** — folder gallery, display-sized image cache, video transcoding, image shader transitions, crossfade fallback, Matugen palette generation.
- **Audio visualizer** — reference-counted Cava bars on a click-through bottom layer.
- **OSD** — volume and brightness feedback.
- **Brightness** — internal panel through `brightnessctl`, DDC/CI fallback through `ddcutil`.
- **System tray** — status notifier icons with DBus menus.

---

## Project layout

```text
shell.qml                 Quickshell entry point
src/
  app/                    bootstrap, surface host, IPC
  core/                   settings store/schema, utilities
  design/                 Theme, Typography, Motion, Metrics, M3 components
  features/               bar, launcher, panels, lock, wallpaper, OSD
  schemas/                pure settings schema data
  services/               audio, network, Bluetooth, media, weather, wallpapers...
native/                   C++/Qt QML modules and helpers
configs/                  managed Niri/Kitty/Foot/Fish presets
matugen/                  palette templates
assets/                   bundled wallpaper, weather art and PAM stack
tools/                    launch, native build, runtime and preset helpers
tests/                    QML unit tests and shell/Python tests
docs/                     architecture and performance notes
```

See [Architecture](docs/ARCHITECTURE.md) and
[Performance](docs/PERFORMANCE.md) for the current project notes.

---

## Development

### Native modules

```sh
cmake -S native -B .build/native -G Ninja \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DATERIA_BUILD_TESTS=ON
cmake --build .build/native --parallel
```

`tools/ateria-shell` performs this build automatically. Native tests:

```sh
ctest --test-dir .build/native --output-on-failure
```

### QML tests

```sh
sh tests/run.sh
```

This uses the Qt 6 `qmltestrunner` (the Qt 5 binary is not compatible) and runs the tests under `tests/unit/`.

### Shaders

```sh
sh scripts/build-shaders.sh
```

This compiles `src/features/wallpaper/shaders/*.frag` with `qsb --qt6`. CI compiles the sources; the checked-in `.qsb` files are used at runtime.

### Shell / Python tests

```sh
sh tests/test_ateria_env.sh
sh tests/test_ateria_runtime.sh
sh tests/test_lock_guardian.sh
python3 tests/test_config_manager.py
```

### Useful environment overrides

| Variable | Effect |
| --- | --- |
| `ATERIA_NATIVE_BUILD_DIR` | Use another native build directory. |
| `ATERIA_NATIVE_QML_INSTALL_DIR` | Install native modules to another prefix. |
| `ATERIA_SKIP_NATIVE_INSTALL=1` | Build without installing. |
| `ATERIA_SKIP_NATIVE_BUILD=1` | Skip native build/install. |
| `ATERIA_WALLPAPER_JOB_TIMEOUT_MS` | Override wallpaper job watchdogs (tests). |

---

## Runtime data

| Path | Purpose |
| --- | --- |
| `~/.config/quickshell/default` | Symlink to this checkout. |
| `~/.config/ateria/settings.json` | Shell settings. |
| `~/.local/state/ateria/` | Matugen runtime config and palette cache. |
| `~/.local/share/ateria/calendar-events.json` | Personal calendar events. |
| `~/.cache/ateria/` | Wallpaper/image caches, media artwork and generated Cava config. |
| `~/.cache/quickshell/` | Quickshell's own runtime cache. |
| `~/.cache/cliphist/db` | Clipboard history. |
| `~/Movies/Screen Recordings/` | Default screen-recording output. |

Preset state and backups live under `~/.local/state/ateria/`. See [configs/README.md](configs/README.md).

---

## Uninstalling

```sh
./tools/ateria-config uninstall niri
./tools/ateria-config uninstall kitty
./tools/ateria-config uninstall foot
./tools/ateria-config uninstall fish

rm ~/.config/quickshell/default
rm -rf ~/.config/ateria ~/.local/state/ateria ~/.local/share/ateria/qml ~/.cache/ateria

# Optional: remove a root-owned PAM stack installed with tools/ateria-pam
./tools/ateria-pam uninstall
```

Remove `~/.cache/quickshell` only if you do not use any other Quickshell configuration.

---

## Credits

Ateria is built on [Quickshell](https://quickshell.org/), [Niri](https://github.com/YaLTeR/niri) and [Matugen](https://github.com/InioX/matugen). Holiday data comes from [Nager.Date](https://github.com/nager/Nager.Date). Weather artwork comes from [bignutty/google-weather-icons](https://github.com/bignutty/google-weather-icons). Bundled Unsplash photography is credited by its filenames in `assets/`.
