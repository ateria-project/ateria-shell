#include "wallpapermedia.h"

#include "wallpaperimagecache.h"

#include <QStringList>

#include <numeric>

namespace WallpaperMedia {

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

QString canonicalFrameRate(const QString &text)
{
    const QStringList parts = text.split(u'/');
    bool numeratorOk = false;
    bool denominatorOk = true;
    qint64 numerator = parts.value(0).toLongLong(&numeratorOk);
    qint64 denominator = parts.size() > 1 ? parts.value(1).toLongLong(&denominatorOk) : 1;
    if (!numeratorOk || !denominatorOk || numerator <= 0 || denominator <= 0)
        return {};
    const qint64 divisor = std::gcd(numerator, denominator);
    numerator /= divisor;
    denominator /= divisor;
    return denominator == 1 ? QString::number(numerator)
                            : QStringLiteral("%1/%2").arg(numerator).arg(denominator);
}

QString normalizedFrameRate(const QString &primary, const QString &fallback)
{
    if (frameRateValue(primary) > 0.0)
        return canonicalFrameRate(primary);
    if (frameRateValue(fallback) > 0.0)
        return canonicalFrameRate(fallback);
    return {};
}

QString videoIdentity(const QString &path,
                      qint64 size,
                      qint64 modified,
                      int width,
                      int height,
                      const QString &frameRate)
{
    return WallpaperImageCache::digest({path,
                                        QString::number(size),
                                        QString::number(modified),
                                        QString::number(width),
                                        QString::number(height),
                                        frameRate,
                                        QString::number(VideoCacheVersion)});
}

} // namespace WallpaperMedia
