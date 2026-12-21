# Installation

Ateria is a Quickshell configuration. It runs inside a Niri session and is normally installed as Quickshell's `default` configuration.

You can let the interactive installer set everything up, or follow the manual steps.

## Automated install

Clone the repository and run the installer from its root:

```sh
git clone https://github.com/ateria-project/ateria-shell.git ~/Projects/ateria-shell
cd ~/Projects/ateria-shell
./install.sh
```

The setup wizard has five steps: runtime packages, optional features, app presets, system integration, and a final review. It detects your distribution, builds the native modules, links the checkout as Quickshell's default configuration and can start the shell. Press Enter at a prompt to accept its displayed default. In the feature and preset menus, enter item numbers to toggle them, `all` or `none` to set the whole list, then press Enter to continue. Use `./install.sh --dry-run` to preview the default plan without prompts or changes, or `./install.sh --yes` to install with the defaults without prompts. Interactive mode requires a terminal.

## Manual install

The manual steps below do the same thing one at a time.

### Before you start

You need:

- A working Niri session.
- Quickshell with Qt 6.6 or newer.
- Git, CMake, Ninja, a C++20 compiler and `pkgconf` for the native modules.
- The runtime helpers listed in the next section.

### 1. Install dependencies

These install the shell itself plus the helpers used by individual features: NetworkManager and BlueZ, PipeWire, UPower, Matugen, brightness control, screen recording, Cava and the UI fonts.

Package names differ between distributions. The following covers Arch Linux, Fedora, Debian/Ubuntu and openSUSE; on other distributions you will need to find the equivalent packages.

#### Arch Linux

```sh
sudo pacman -S --needed \
  quickshell qt6-base qt6-declarative qt6-multimedia qt6-wayland \
  cmake ninja gcc pkgconf \
  networkmanager libnm bluez bluez-utils \
  pipewire wireplumber upower \
  niri matugen ffmpeg \
  brightnessctl ddcutil gpu-screen-recorder cava \
  ttf-material-symbols-variable
```

#### Fedora

```sh
sudo dnf install \
  quickshell niri matugen \
  qt6-qtbase-devel qt6-qtdeclarative-devel qt6-qtmultimedia-devel qt6-qtwayland-devel \
  qt6-qt5compat qt6-qtimageformats qt6-qtsvg \
  cmake ninja-build gcc-c++ pkgconf-pkg-config \
  NetworkManager NetworkManager-libnm-devel bluez \
  pipewire wireplumber upower ffmpeg-free \
  brightnessctl ddcutil cava
```

`ffmpeg-free` is the Fedora build; the full `ffmpeg` is available from RPM Fusion if you need more codecs.

#### Debian / Ubuntu

```sh
sudo apt install \
  qt6-base-dev qt6-declarative-dev qt6-multimedia-dev qt6-wayland-dev \
  cmake ninja-build g++ pkg-config \
  network-manager libnm-dev bluez \
  pipewire wireplumber upower ffmpeg \
  brightnessctl ddcutil cava
```

#### openSUSE

```sh
sudo zypper install \
  niri \
  qt6-base-devel qt6-declarative-devel qt6-multimedia-devel qt6-wayland-devel \
  qt6-svg qt6-imageformats \
  cmake ninja gcc-c++ pkg-config \
  NetworkManager NetworkManager-devel bluez \
  pipewire wireplumber upower ffmpeg \
  brightnessctl ddcutil cava
```

Multimedia packages on openSUSE may come from the Packman repository depending on your setup.

#### Packages that are not in every distribution

Some components are missing from some distributions' repositories. Install them from the sources below if your package manager does not have them:

| Package | Notes |
| --- | --- |
| quickshell | Fedora: `quickshell` (official) or COPR `errornointernet/quickshell`. Debian: testing/sid, or `trixie-backports` on Debian 13. Ubuntu: PPA `ppa:avengemedia/danklinux`. openSUSE: OBS `home:AvengeMedia:danklinux`. |
| niri | Fedora: official or COPR `yalter/niri`. Ubuntu 25.10+: official. Debian: OBS `home:AvengeMedia:danklinux` or pacstall. openSUSE Tumbleweed: official. |
| matugen | Fedora: official. Debian/Ubuntu: `cargo install matugen` or a GitHub release binary. openSUSE: OBS. |
| gpu-screen-recorder | Fedora: COPR `brycensranch/gpu-screen-recorder-git`. Other distributions: build from source. |
| UI fonts | Material Symbols is packaged on most distributions (Arch: `ttf-material-symbols-variable`). Google Sans and Google Sans Code are not in distribution repositories: on Arch they are AUR packages (`ttf-google-sans`, `ttf-google-sans-code-vf`), and otherwise download them, copy the files to `~/.local/share/fonts` and run `fc-cache -f`. The UI falls back to the system fonts if they are missing. |

> If you skip optional helpers, the rest of the shell still runs. The related feature will stay unavailable until you install the missing package.

### 2. Clone the repository

```sh
git clone https://github.com/ateria-project/ateria-shell.git ~/Projects/ateria-shell
cd ~/Projects/ateria-shell
```

### 3. Link it as the default configuration

```sh
mkdir -p ~/.config/quickshell
ln -sfn "$PWD" ~/.config/quickshell/default
```

This replaces an existing symlink at that path. If `~/.config/quickshell/default` is a real directory, move it somewhere else first.

### 4. Start the shell

```sh
./tools/ateria-shell -d
```

The launcher builds the native modules, installs them under `~/.local/share/ateria/qml`, and starts Quickshell detached from the terminal (`-d`). Drop `-d` if you want startup logs in the foreground. You can run it again later to rebuild after an update.

## Update

```sh
cd ~/Projects/ateria-shell
git pull
./tools/ateria-shell -d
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
