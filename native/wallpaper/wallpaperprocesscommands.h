#pragma once

#include "wallpaperentry.h"

#include <QStringList>

// FFprobe/FFmpeg argument construction for probing, transcoding and thumbnails.
namespace WallpaperProcessCommands {

QStringList probeArguments(const QString &path);
QStringList transcodeArguments(const WallpaperEntry &entry,
                               bool hardware,
                               const QString &hardwareDevice,
                               const QString &temporaryPath);
QStringList thumbnailArguments(const QString &input, const QString &temporaryPath);

} // namespace WallpaperProcessCommands
