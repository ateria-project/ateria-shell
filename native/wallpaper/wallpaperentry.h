#pragma once

#include <QString>
#include <QVariantMap>

// One wallpaper cache entry. Shared by the manager, scanner and transcoder so
// cache state does not depend on WallpaperManager's private class.
struct WallpaperEntry {
    QString source;
    QString localPath;
    QString status = QStringLiteral("checking");
    double progress = 0.0;
    QString playbackPath;
    QString thumbnailStatus = QStringLiteral("failed");
    QString thumbnailPath;
    QString error;
    qint64 sourceSize = 0;
    qint64 sourceModified = 0;
    int sourceWidth = 0;
    int sourceHeight = 0;
    double duration = 0.0;
    QString sourceFrameRate;
    int targetWidth = 0;
    int targetHeight = 0;
    QString targetFrameRate;

    QVariantMap toVariant() const;
};
