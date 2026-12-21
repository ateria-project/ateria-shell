<div align="center">

# Ateria Shell

A Material 3 desktop shell for [Niri](https://github.com/YaLTeR/niri), built with [Quickshell](https://quickshell.org/) and Qt 6.

[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue.svg)](LICENSE)
[![Qt 6](https://img.shields.io/badge/Qt-6-41CD52?logo=qt&logoColor=white)](https://www.qt.io/)
[![Quickshell](https://img.shields.io/badge/Quickshell-powered-7A5AF8)](https://quickshell.org/)
[![Niri](https://img.shields.io/badge/Niri-Wayland-4B8BBE)](https://github.com/YaLTeR/niri)

[Features](#features) · [Install](#install) · [Documentation](#documentation)

</div>

<table width="100%">
  <tr>
    <td width="50%"><a href="docs/showcase/wallpaper-switcher.webp"><img src="docs/showcase/wallpaper-switcher.webp" width="100%" alt="Wallpaper switcher with fanned wallpaper cards" /></a></td>
    <td width="50%"><a href="docs/showcase/home-widgets.webp"><img src="docs/showcase/home-widgets.webp" width="100%" alt="Home screen widgets on the desktop" /></a></td>
  </tr>
  <tr>
    <td width="50%"><a href="docs/showcase/wallpaper.webp"><img src="docs/showcase/wallpaper.webp" width="100%" alt="Wallpaper with audio visualizer" /></a></td>
    <td width="50%"><a href="docs/showcase/quick-settings.webp"><img src="docs/showcase/quick-settings.webp" width="100%" alt="Quick settings panel" /></a></td>
  </tr>
</table>

## Features

- **Bar:** workspaces, clock, weather, media, tray, notifications, network, Bluetooth, volume, battery and recording status.
- **Quick settings:** Wi-Fi, Bluetooth, DND, power saver, volume, brightness, media and screen recording.
- **Launcher:** fuzzy search over desktop entries, with keyboard navigation.
- **Notifications:** history, toasts, DND and recording/session alerts.
- **Calendar and weather:** events, public holidays and Open-Meteo forecasts.
- **Clipboard:** native clipboard history with search and clear.
- **Wallpaper:** gallery, video transcoding, shader transitions and Matugen palettes.
- **Home screen widgets:** placeable desktop widgets on a snapped grid with per-monitor layouts.
- **Audio visualizer:** Cava bars on a click-through layer.
- **Lock screen:** PAM authentication, compositor lock and recovery guardian.
- **Session:** idle display-off, lock and suspend rules.
- **OSD and brightness:** on-screen volume and brightness, via `brightnessctl` and `ddcutil`.
- **Tray:** status notifier icons with DBus menus.

## Install

Ateria targets Linux with Niri. See [docs/INSTALL.md](docs/INSTALL.md) for packages and setup - it covers Arch Linux, Fedora, Debian/Ubuntu and openSUSE.

## Documentation

- [Installation](docs/INSTALL.md)
- [Configuration](docs/CONFIGURATION.md)
- [Development](docs/DEVELOPMENT.md)
- [Features](docs/FEATURES.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Performance](docs/PERFORMANCE.md)
- [Config presets](configs/README.md)

## Credits

Built on [Quickshell](https://quickshell.org/), [Niri](https://github.com/YaLTeR/niri) and [Matugen](https://github.com/InioX/matugen). Holiday data from [Nager.Date](https://github.com/nager/Nager.Date), weather icons from [bignutty/google-weather-icons](https://github.com/bignutty/google-weather-icons). Some of the desktop widget designs are ported from [end4-pC](https://github.com/pctrade/end4-pC), and the Material shape geometry comes from Google's Material 3 shapes library (Apache-2.0, license kept alongside it). Unsplash photos are credited in `assets/`.

## License

GPL-3.0. See [LICENSE](LICENSE).
