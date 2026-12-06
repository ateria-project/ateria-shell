# Memory benchmark

Latest measurement of the main shell process (2026-12-04):

- same user configuration and caches
- static wallpaper and visualizer enabled
- tuned runtime environment
- no `ffmpeg` wallpaper-cache jobs running
- PSS from `/proc/<pid>/smaps_rollup`
- fresh = about 4 seconds after `Configuration Loaded`
- idle = about 20 seconds later
- settings = settings panel opened, then 3 seconds of settling

| State | PSS |
| --- | ---: |
| Fresh start | 243 MiB |
| Idle | 241 MiB |
| Settings open | 262 MiB |

The shell idles at about **240 MiB PSS**, of which roughly **170 MiB is
anonymous memory**. Cava and transient wallpaper helper processes are separate
and excluded from these figures.

## Eagerly mounted surfaces

Only persistent shell surfaces are created at startup:

- wallpaper and visualizer, one per screen
- bar, one per screen
- OSD
- lock surface
- IPC

Quick Settings, launcher, calendar, clipboard, weather, wallpaper switcher,
settings, notification panel/overlay and the Bluetooth pairing overlay are
created on first request and released after their close transition. This keeps
idle memory close to the cost of the bar and background surfaces while still
allowing panels to open quickly after the first use.
