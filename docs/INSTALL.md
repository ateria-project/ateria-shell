# Installation

Ateria is a Quickshell configuration. It runs inside a Niri session and is normally installed as Quickshell's `default` configuration.

The package list below uses Arch Linux names. Other distributions work too, but you will need to find the equivalent packages.

## Before you start

You need:

- A working Niri session.
- Quickshell with Qt 6.6 or newer.
- Git, CMake, Ninja, a C++20 compiler and `pkgconf` for the native modules.
- The runtime helpers listed in the next section.

## Install dependencies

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

This installs the shell itself plus the helpers used by individual features: NetworkManager and BlueZ, PipeWire, UPower, Matugen, clipboard history, brightness control, screen recording, Cava and the UI fonts.

> If you skip optional helpers, the rest of the shell still runs. The related feature will stay unavailable until you install the missing package.

## Install Ateria

### 1. Clone the repository

```sh
git clone https://github.com/ateria-project/ateria-shell.git ~/Projects/ateria-shell
cd ~/Projects/ateria-shell
```

### 2. Link it as the default configuration

```sh
mkdir -p ~/.config/quickshell
ln -sfn "$PWD" ~/.config/quickshell/default
```

This replaces an existing symlink at that path. If `~/.config/quickshell/default` is a real directory, move it somewhere else first.

### 3. Start the shell

```sh
./tools/ateria-shell
```

The launcher builds the native modules, installs them under `~/.local/share/ateria/qml`, and starts Quickshell. You can run it again later to rebuild after an update.

## Update

```sh
cd ~/Projects/ateria-shell
git pull
./tools/ateria-shell
```

Application presets are updated separately:

```sh
./tools/ateria-config update
```

## Optional setup

### Application presets

Ateria can install matching configurations for Niri, Kitty, Foot and Fish. Presets keep personal changes in user-owned files, so updates do not overwrite your settings.

```sh
./tools/ateria-config list
./tools/ateria-config install niri
./tools/ateria-config install kitty
./tools/ateria-config install foot
./tools/ateria-config install fish
```

See [configs/README.md](../configs/README.md) for file locations, load order, backups and update behavior.

### Lock screen PAM

For a real session lock, install the dedicated PAM stack as root:

```sh
./tools/ateria-pam install
./tools/ateria-pam status
```

The helper calls `sudo` when needed. Without this file, the lock screen falls back to the development copy in `assets/pam.d/ateria-lock`.

### Start on login

The Niri preset already starts Ateria at login. If you use a custom Niri configuration, add this line:

```kdl
spawn-at-startup "sh" "-lc" ". ~/.config/niri/ateria/ateria-env.sh && exec qs"
```

## Uninstall

Stop the shell first, then remove the presets and files you no longer need:

```sh
./tools/ateria-config uninstall niri
./tools/ateria-config uninstall kitty
./tools/ateria-config uninstall foot
./tools/ateria-config uninstall fish

rm ~/.config/quickshell/default
rm -rf ~/.config/ateria ~/.local/state/ateria ~/.local/share/ateria/qml ~/.cache/ateria

# Optional: remove the root-owned PAM stack
./tools/ateria-pam uninstall
```

The state directory also contains preset backups, so removing `~/.local/state/ateria` deletes them. Leave `~/.cache/quickshell` alone if you use other Quickshell configurations.

## If something goes wrong

See [Troubleshooting](TROUBLESHOOTING.md), or run `./tools/ateria-shell` from a terminal to see the startup error.
