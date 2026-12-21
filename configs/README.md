# Ateria configuration presets

Ateria includes optional configuration presets for Niri, Kitty, Foot and Fish. Each preset has a managed base configuration, generated colors, and user-owned files for personal changes.

The configuration manager installs only the components you select. It also checks whether the target application is installed before it continues.

## Requirements

- A POSIX shell and the standard coreutils (present on every supported distribution).
- No extra runtime or third-party packages.
- The target application, unless you use `--force`.

Run the commands from the Ateria project root.

## Supported components

| Component | Managed files | User-owned files | Generated colors |
| --- | --- | --- | --- |
| Niri | `config.kdl`, `ateria/defaults.kdl`, `ateria/ateria-env.sh`, `ateria/binds.kdl`, `ateria/rules.kdl` | `applications.kdl`, `user-config.kdl` | `ateria/colors.kdl` |
| Kitty | `kitty.conf` | `user.conf` | `ateria-colors.conf` |
| Foot | `foot.ini`, `ateria/defaults.ini`, `ateria/apply-colors` | `user.ini` | `ateria-colors.ini`, `foot-sequences` |
| Fish | `config.fish` | `user.fish`, `user-colors.fish` | `ateria-colors.fish` |

Ateria owns the managed files. Put personal changes in the user-owned files.

| File type | Behavior |
| --- | --- |
| Managed | Installed by Ateria and replaced on update when unchanged. |
| User-owned | Created only when missing. Never overwritten. |
| Generated | Written by Matugen when the wallpaper palette changes. |

Matugen writes the generated color files through `tools/ateria-matugen`. The launcher resolves paths from `XDG_CONFIG_HOME` and `XDG_STATE_HOME`, and reloads only the components that are installed after a palette change.

## Commands

### List components

```sh
./tools/ateria-config list
```

`available` means the required application commands exist. `not detected` means one or more of them are missing.

### Install a component

```sh
./tools/ateria-config install niri
./tools/ateria-config install kitty
./tools/ateria-config install foot
./tools/ateria-config install fish
```

If the manifest defines validation, the manager validates the component first. It then shows each managed file it will replace and asks for confirmation.

Use `--yes` for a noninteractive install:

```sh
./tools/ateria-config install niri --yes
```

Use `--force` when the application is not installed:

```sh
./tools/ateria-config install niri --force
```

### Show status

```sh
./tools/ateria-config status
./tools/ateria-config status niri
```

Status includes local changes and available preset updates.

### Update components

```sh
./tools/ateria-config update niri
./tools/ateria-config update
```

The manager replaces an unchanged managed file when Ateria has a new version. It preserves managed files that contain local changes. If a file conflicts, the new preset is written next to it with a `.new` suffix. Review that file and merge the changes by hand.

### Uninstall a component

```sh
./tools/ateria-config uninstall niri
./tools/ateria-config uninstall niri --yes
```

Uninstalling follows these rules:

1. Unchanged managed files are removed.
2. Managed files with local changes are preserved.
3. Original files are restored when their destinations are empty.
4. Original symlinks are restored when their destinations are empty.
5. User-owned files and generated color files are kept.

## File load order

Each preset loads generated colors before user-owned settings, so personal settings take priority.

### Niri

1. `ateria/colors.kdl`
2. `ateria/defaults.kdl`
3. `applications.kdl`
4. `ateria/binds.kdl`
5. `ateria/rules.kdl`
6. `user-config.kdl`

#### Runtime environment

The Niri preset installs `ateria/ateria-env.sh`, which `defaults.kdl` sources before starting Quickshell. The script:

- bounds Quickshell's jemalloc arenas;
- selects the low-power VAAPI path when available;
- limits GLVND to the EGL driver for the compositor's GPU.

If the GPU or GLVND driver cannot be identified, the script leaves the system default in place. Set `ATERIA_EGL_VENDOR=none`, or set `__EGL_VENDOR_LIBRARY_FILENAMES` yourself, to disable the EGL selection. Applications launched from the launcher always get the unrestricted environment.

#### Application keybinds

Edit `~/.config/niri/applications.kdl` to choose the applications Niri opens.

| Keybind | Variable | Default |
| --- | --- | --- |
| `Mod+T` | `ATERIA_TERMINAL` | `kitty` |
| `Mod+W` | `ATERIA_BROWSER` | `firefox` |
| `Mod+C` | `ATERIA_EDITOR` | `code` |
| `Mod+E` | `ATERIA_FILE_MANAGER` | `thunar` |
| `Ctrl+Alt+V` | `ATERIA_AUDIO_SETTINGS` | `pavucontrol` |

The values can contain command arguments. Niri reloads the variables and keybinds when the file changes. `Mod+Ctrl+C` centers a column, and `Mod+G` toggles the tabbed column display.

### Kitty

1. `ateria-colors.conf`
2. Settings in `kitty.conf`
3. `user.conf`

### Foot

1. `ateria-colors.ini`
2. `ateria/defaults.ini`
3. `user.ini`

Matugen writes Foot's OSC color sequences to the Ateria state directory and sends them to open terminals after each palette change. Fish sends the saved sequences to each new Foot terminal during startup.

Restart Foot to apply changes to anything other than colors.

### Fish

Fish loads `ateria-colors.fish` before each prompt, then `user-colors.fish` so personal colors take priority. `user.fish` is loaded after the other preset settings during shell startup.

## Backups

Existing managed files are backed up during installation. Backups are stored in:

```text
$XDG_STATE_HOME/ateria/backups/
```

If `XDG_STATE_HOME` is not set, the path is `~/.local/state/ateria/backups/`.

Each installation gets a directory named with a UTC timestamp and the component name. The `backup.json` file records each original destination. Backups are kept after uninstallation.

## State file

Component state and installed file hashes are stored in:

```text
$XDG_STATE_HOME/ateria/configs.json
```

If `XDG_STATE_HOME` is not set, the path is `~/.local/state/ateria/configs.json`.

Do not edit the state file while the configuration manager is running.
