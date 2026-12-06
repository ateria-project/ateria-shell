#include "wallpaperentry.h"

#include <QUrl>

namespace {

QString fileUrl(const QString &path)
{
    return QUrl::fromLocalFile(path).toString(QUrl::FullyEncoded);
}

} // namespace

QVariantMap WallpaperEntry::toVariant() const
{
    return {{QStringLiteral("localPath"), localPath},
            {QStringLiteral("status"), status},
            {QStringLiteral("progress"), progress},
            {QStringLiteral("playbackPath"), playbackPath},
            {QStringLiteral("playbackSource"), playbackPath.isEmpty() ? QString() : fileUrl(playbackPath)},
            {QStringLiteral("thumbnailStatus"), thumbnailStatus},
            {QStringLiteral("thumbnailSource"),
             thumbnailStatus == QStringLiteral("ready") && !thumbnailPath.isEmpty()
                 ? fileUrl(thumbnailPath)
                 : QString()},
            {QStringLiteral("error"), error}};
}
