#include "wallpapercachecodec.h"

#include <QFile>
#include <QJsonValue>
#include <QStringList>

#include <sys/stat.h>

#include <cmath>

namespace WallpaperCacheCodec {

namespace {

qint64 jsonInteger(const QJsonObject &object, const QString &key)
{
    return object.value(key).toVariant().toLongLong();
}

double frameRateValue(const QString &text)
{
    const QStringList parts = text.split(u'/');
    bool numeratorOk = false;
    bool denominatorOk = true;
    const double numerator = parts.value(0).toDouble(&numeratorOk);
    const double denominator = parts.size() > 1 ? parts.value(1).toDouble(&denominatorOk) : 1.0;
    if (!numeratorOk || !denominatorOk || numerator <= 0.0 || denominator <= 0.0)
        return 0.0;
    return numerator / denominator;
}

} // namespace

qint64 modifiedNanoseconds(const QString &path)
{
    struct stat metadata {};
    const QByteArray encodedPath = QFile::encodeName(path);
    if (::stat(encodedPath.constData(), &metadata) != 0)
        return 0;
    return static_cast<qint64>(metadata.st_mtim.tv_sec) * 1'000'000'000
        + static_cast<qint64>(metadata.st_mtim.tv_nsec);
}

QJsonObject storedEntry(const WallpaperEntry &entry)
{
    const QFileInfo cacheInfo(entry.playbackPath);
    const bool generated = entry.status != QStringLiteral("original") && cacheInfo.isFile();
    return {{QStringLiteral("sourceSize"), QString::number(entry.sourceSize)},
            {QStringLiteral("sourceMtimeNs"), QString::number(entry.sourceModified)},
            {QStringLiteral("sourceWidth"), entry.sourceWidth},
            {QStringLiteral("sourceHeight"), entry.sourceHeight},
            {QStringLiteral("duration"), entry.duration},
            {QStringLiteral("sourceFrameRate"), entry.sourceFrameRate},
            {QStringLiteral("targetWidth"), entry.targetWidth},
            {QStringLiteral("targetHeight"), entry.targetHeight},
            {QStringLiteral("targetFrameRate"), entry.targetFrameRate},
            {QStringLiteral("cachePath"), generated ? entry.playbackPath : QString()},
            {QStringLiteral("cacheSize"),
             generated ? QString::number(cacheInfo.size()) : QStringLiteral("0")},
            {QStringLiteral("cacheMtimeNs"),
             generated ? QString::number(modifiedNanoseconds(cacheInfo.absoluteFilePath()))
                       : QStringLiteral("0")},
            {QStringLiteral("thumbnailPath"), entry.thumbnailPath}};
}

std::optional<WallpaperEntry> entryFromManifest(const QString &source,
                                                const QFileInfo &sourceInfo,
                                                const QJsonObject &stored)
{
    if (stored.isEmpty()
        || jsonInteger(stored, QStringLiteral("sourceSize")) != sourceInfo.size()
        || jsonInteger(stored, QStringLiteral("sourceMtimeNs"))
            != modifiedNanoseconds(sourceInfo.absoluteFilePath())) {
        return std::nullopt;
    }

    WallpaperEntry entry;
    entry.source = source;
    entry.localPath = sourceInfo.absoluteFilePath();
    entry.sourceSize = sourceInfo.size();
    entry.sourceModified = modifiedNanoseconds(sourceInfo.absoluteFilePath());
    entry.sourceWidth = stored.value(QStringLiteral("sourceWidth")).toInt();
    entry.sourceHeight = stored.value(QStringLiteral("sourceHeight")).toInt();
    entry.duration = stored.value(QStringLiteral("duration")).toDouble();
    entry.sourceFrameRate = stored.value(QStringLiteral("sourceFrameRate")).toString();
    if (entry.sourceWidth < 1 || entry.sourceHeight < 1 || entry.duration <= 0.0
        || frameRateValue(entry.sourceFrameRate) <= 0.0) {
        return std::nullopt;
    }
    return entry;
}

bool storedCacheMatches(const QJsonObject &stored, const QString &path)
{
    const QFileInfo info(path);
    return stored.value(QStringLiteral("cachePath")).toString() == path && info.isFile()
        && info.size() > 0 && jsonInteger(stored, QStringLiteral("cacheSize")) == info.size()
        && jsonInteger(stored, QStringLiteral("cacheMtimeNs"))
            == modifiedNanoseconds(info.absoluteFilePath());
}

} // namespace WallpaperCacheCodec
