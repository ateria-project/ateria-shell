#include "wallpaperscanplanner.h"

#include "wallpapercachecodec.h"
#include "wallpaperimagecache.h"
#include "wallpapermedia.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>

namespace WallpaperScanPlanner {

namespace {

bool isNonemptyFile(const QString &path)
{
    const QFileInfo info(path);
    return info.isFile() && info.size() > 0;
}

} // namespace

WallpaperScanPlan plan(WallpaperEntry entry,
                       int requestWidth,
                       int requestHeight,
                       bool rebuild,
                       const QString &cacheDirectory,
                       const QJsonObject &stored)
{
    WallpaperScanPlan result;
    entry.localPath = QFileInfo(entry.localPath).absoluteFilePath();

    const QSize target = WallpaperImageCache::targetDimensions(entry.sourceWidth,
                                                               entry.sourceHeight,
                                                               requestWidth,
                                                               requestHeight,
                                                               true);
    entry.targetWidth = target.width();
    entry.targetHeight = target.height();
    const bool requiresTranscode = target.width() != entry.sourceWidth
        || target.height() != entry.sourceHeight;
    entry.targetFrameRate = requiresTranscode
            && WallpaperMedia::frameRateValue(entry.sourceFrameRate)
                > WallpaperMedia::MaximumFrameRate
        ? QStringLiteral("30")
        : entry.sourceFrameRate;

    entry.thumbnailPath = QDir(cacheDirectory)
                              .filePath(QStringLiteral("thumbnails/%1.jpg")
                                            .arg(WallpaperImageCache::thumbnailIdentity(entry.localPath,
                                                                                        entry.sourceSize,
                                                                                        entry.sourceModified)));
    entry.thumbnailStatus = isNonemptyFile(entry.thumbnailPath) ? QStringLiteral("ready")
                                                                : QStringLiteral("queued");
    result.retainedThumbnail = entry.thumbnailPath;

    if (!requiresTranscode) {
        entry.status = QStringLiteral("original");
        entry.progress = 1.0;
        entry.playbackPath = entry.localPath;
    } else {
        const QString generatedPath = QDir(cacheDirectory)
                                          .filePath(WallpaperMedia::videoIdentity(entry.localPath,
                                                                                  entry.sourceSize,
                                                                                  entry.sourceModified,
                                                                                  entry.targetWidth,
                                                                                  entry.targetHeight,
                                                                                  entry.targetFrameRate)
                                                    + QStringLiteral(".mp4"));
        const bool storedProfileMatches = stored.value(QStringLiteral("targetWidth")).toInt()
                == entry.targetWidth
            && stored.value(QStringLiteral("targetHeight")).toInt() == entry.targetHeight
            && WallpaperMedia::normalizedFrameRate(
                   stored.value(QStringLiteral("targetFrameRate")).toString())
                == WallpaperMedia::normalizedFrameRate(entry.targetFrameRate);
        const QString storedPath = stored.value(QStringLiteral("cachePath")).toString();
        const QString reusablePath = storedProfileMatches ? storedPath : QString();
        if (!rebuild && !reusablePath.isEmpty()
            && WallpaperCacheCodec::storedCacheMatches(stored, reusablePath)) {
            entry.status = QStringLiteral("ready");
            entry.progress = 1.0;
            entry.playbackPath = reusablePath;
            result.retainedVideo = reusablePath;
        } else {
            QFile::remove(generatedPath);
            entry.status = QStringLiteral("queued");
            entry.progress = 0.0;
            entry.playbackPath = generatedPath;
        }
    }

    result.entry = entry;
    return result;
}

} // namespace WallpaperScanPlanner
