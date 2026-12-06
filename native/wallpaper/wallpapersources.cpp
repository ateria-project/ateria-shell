#include "wallpapersources.h"

#include <QDir>
#include <QFileInfo>
#include <QSet>
#include <QUrl>

namespace WallpaperSources {

QString localPath(const QString &source)
{
    const QUrl url(source);
    return url.isLocalFile() ? url.toLocalFile() : source;
}

bool isVideo(const QString &source)
{
    const QString suffix = QFileInfo(localPath(source)).suffix().toLower();
    return suffix == QStringLiteral("mp4") || suffix == QStringLiteral("webm")
        || suffix == QStringLiteral("mkv") || suffix == QStringLiteral("gif");
}

bool isImage(const QString &source)
{
    const QString suffix = QFileInfo(localPath(source)).suffix().toLower();
    return suffix == QStringLiteral("png") || suffix == QStringLiteral("jpg")
        || suffix == QStringLiteral("jpeg") || suffix == QStringLiteral("webp");
}

QStringList uniqueVideoSources(const QVariantList &sources)
{
    QStringList result;
    QSet<QString> seen;
    for (const QVariant &value : sources) {
        const QString source = value.toString();
        if (!isVideo(source) || seen.contains(source))
            continue;
        seen.insert(source);
        result.append(source);
    }
    return result;
}

} // namespace WallpaperSources
