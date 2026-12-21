# Development

## Requirements

- Qt 6.6 or newer with the Declarative, Quick, Network, DBus and Multimedia modules.
- CMake 3.24 or newer, Ninja, `pkgconf` and a C++20 compiler.
- `qmltestrunner` from Qt Declarative for the QML tests.
- `qsb` from the Qt Shader Tools package for the shaders.

On Arch Linux, the packages in the [installation guide](INSTALL.md) already cover the runtime. Add the Qt development packages if your system splits them out.

## Build the native modules

```sh
cmake -S native -B .build/native -G Ninja \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DATERIA_BUILD_TESTS=ON
cmake --build .build/native --parallel
```

The normal launcher uses a separate configuration with tests disabled. You can build and install the runtime modules with:

```sh
./tools/ateria-native-modules
```

Modules are installed under `~/.local/share/ateria/qml` by default. Set `ATERIA_NATIVE_QML_INSTALL_DIR` to use a different prefix.

## Run the shell

```sh
./tools/ateria-shell
```

This builds the native modules, installs them and starts Quickshell. Run it from a terminal while developing so startup errors are visible; add `-d` to detach it and run in the background instead.

## Tests

Build the native modules before running the QML tests. `tests/run.sh` adds `.build/native/qml` to `QML_IMPORT_PATH`.

| Suite | Command | Notes |
| --- | --- | --- |
| Native | `ctest --test-dir .build/native --output-on-failure` | Requires the CMake build with `ATERIA_BUILD_TESTS=ON`. |
| QML | `sh tests/run.sh` | Uses Qt 6 `qmltestrunner` and runs `tests/unit/`. |
| Environment helper | `sh tests/test_ateria_env.sh` | Tests the GPU and EGL selection. |
| Runtime helper | `sh tests/test_ateria_runtime.sh` | Tests the runtime check and relaunch logic. |
| Lock guardian | `sh tests/test_lock_guardian.sh` | Tests the lock recovery helper. |
| Config manager | `sh tests/test_config_manager.sh` | Exercises the preset manager and the Matugen launcher. |

If `qmltestrunner` is not on your `PATH`, set `QMLTESTRUNNER` to the Qt 6 binary. The Qt 5 version is not compatible.

The launcher may reconfigure `.build/native` with `ATERIA_BUILD_TESTS=OFF`. Re-run the configure command above before running `ctest` again after launching the shell.

## Shaders

```sh
sh scripts/build-shaders.sh
```

This compiles `src/features/wallpaper/shaders/*.frag` with `qsb --qt6`. Set `QSB` if `qsb` is not on your `PATH`. CI compiles the sources, and the checked-in `.qsb` files are used at runtime.

## Layering check

```sh
sh scripts/check-layering.sh
```

The check enforces the dependency rules from the [architecture guide](ARCHITECTURE.md). Services must not import features or the design system. Features must use `QtQuick.Templates` or the shared `src/design/components/` instead of importing `QtQuick.Controls` directly.

## Environment variables

| Variable | Effect |
| --- | --- |
| `ATERIA_NATIVE_BUILD_DIR` | Use a different native build directory. |
| `ATERIA_NATIVE_QML_INSTALL_DIR` | Install the native QML modules somewhere else. |
| `ATERIA_SKIP_NATIVE_INSTALL=1` | Build the native modules without installing them. |
| `ATERIA_SKIP_NATIVE_BUILD=1` | Skip the native build and install step. |
| `ATERIA_WALLPAPER_JOB_TIMEOUT_MS` | Override the wallpaper job watchdog, mostly for tests. |

## Continuous integration

The [CI workflow](../.github/workflows/ci.yml) runs on every push and pull request. It checks the QML tests, layering and shaders, lints plain JavaScript modules, and builds and tests the native modules.

## Source layout

See [Architecture](ARCHITECTURE.md) for the source tree, dependency direction and boot order.
