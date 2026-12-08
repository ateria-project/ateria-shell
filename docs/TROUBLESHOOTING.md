# Troubleshooting

## The shell does not start

Run the launcher from a terminal so the error is visible:

```sh
cd ~/Projects/ateria-shell
./tools/ateria-shell
```

Check that Quickshell, Qt 6 and Niri are installed, and that you are inside a Niri session. If Quickshell is not found, install the Quickshell package for your distribution.

## The native build fails

Install the build tools and Qt development packages:

```sh
sudo pacman -S --needed cmake ninja gcc pkgconf qt6-base qt6-declarative
```

If the existing build cache points at an old Qt version or a missing toolchain, remove it and build again:

```sh
rm -rf .build/native
./tools/ateria-shell
```

## The lock screen falls back to the development PAM stack

Install the system PAM file:

```sh
./tools/ateria-pam install
./tools/ateria-pam status
```

The status command should report `/etc/pam.d/ateria-lock` as installed.

## A preset says "not detected"

The preset manager checks for the application command before installing. Install the application, or use `--force` if you want to install the preset anyway:

```sh
./tools/ateria-config install niri --force
```

## Clipboard history stays empty

Install `cliphist` and `wl-clipboard`, then make sure clipboard capture is enabled in the settings panel. Copying text while the shell is not running will not add entries.

## Brightness controls do nothing

Install `brightnessctl` for internal panels or `ddcutil` for external monitors. Some monitors need DDC/CI enabled in their own menu.

## The weather location is wrong

Open settings, go to Weather, and set an explicit location. Leaving the field empty uses IP-based detection.

## Settings changes are not saved

Check that `~/.config/ateria` exists and is writable by your user. If it is missing, create it and restart the shell:

```sh
mkdir -p ~/.config/ateria
```

If the settings file was edited by hand or is corrupt, the shell writes a `.bak` copy and starts with defaults. Stop the shell before editing `settings.json`.

## Video wallpapers do not work

Install `ffmpeg`. Transcoding can take a while the first time a video wallpaper is selected.

## Screen recording does not start

Install `gpu-screen-recorder` and check the output directory in the screen recording settings. The default output path is `~/Movies/Screen Recordings/`.
