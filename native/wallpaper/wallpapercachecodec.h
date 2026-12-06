#pragma once

#include "wallpaperentry.h"

#include <QFileInfo>
#include <QJsonObject>

#include <optional>

// Encoding and validation for wallpaper manifest entries. Kept independent of
// WallpaperManager so scanner/transcoder code can share it.
namespace WallpaperCacheCodec {

QJsonObject storedEntry(const WallpaperEntry &entry);
std::optional<WallpaperEntry> entryFromManifest(const QString &source,
                                                const QFileInfo &sourceInfo,
                                                const QJsonObject &stored);
bool storedCacheMatches(const QJsonObject &stored, const QString &path);
qint64 modifiedNanoseconds(const QString &path);

} // namespace WallpaperCacheCodec
