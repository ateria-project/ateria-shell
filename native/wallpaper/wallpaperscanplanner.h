#pragma once

#include "wallpaperentry.h"

#include <QJsonObject>
#include <QString>

struct WallpaperScanPlan {
    WallpaperEntry entry;
    QString retainedVideo;
    QString retainedThumbnail;
};

// Decides the cache state for one scanned source: target size, transcode need,
// reusable cache path, thumbnail path and queue status.
namespace WallpaperScanPlanner {

WallpaperScanPlan plan(WallpaperEntry entry,
                       int requestWidth,
                       int requestHeight,
                       bool rebuild,
                       const QString &cacheDirectory,
                       const QJsonObject &stored);

} // namespace WallpaperScanPlanner
