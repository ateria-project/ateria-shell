#pragma once

#include <QString>

// Frame-rate normalization and cache identity helpers shared by the wallpaper
// scanner and transcoder.
namespace WallpaperMedia {

inline constexpr double MaximumFrameRate = 30.0;
inline constexpr int VideoCacheVersion = 1;

double frameRateValue(const QString &text);
QString canonicalFrameRate(const QString &text);
QString normalizedFrameRate(const QString &primary, const QString &fallback = {});
QString videoIdentity(const QString &path,
                      qint64 size,
                      qint64 modified,
                      int width,
                      int height,
                      const QString &frameRate);

} // namespace WallpaperMedia
