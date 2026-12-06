#pragma once

#include <QSize>
#include <QString>
#include <QStringList>
#include <QVariantMap>

/*
 * Display-sized image cache: target sizing, content identity, atomic PNG
 * generation and bounded eviction. Kept independent of WallpaperManager so it
 * can be tested without a running shell.
 */
namespace WallpaperImageCache {

inline constexpr int Version = 1;
inline constexpr int Limit = 8;
inline constexpr int ThumbnailWidth = 640;
inline constexpr int ThumbnailVersion = 1;

QSize targetDimensions(int width, int height, int maximumWidth, int maximumHeight, bool even);
QString digest(const QStringList &fields);
QString imageIdentity(const QString &path, qint64 size, qint64 modified, int width, int height);
QString thumbnailIdentity(const QString &path, qint64 size, qint64 modified);
void removeMatchingFiles(const QString &directory, const QStringList &filters);
void cleanup(const QString &cachePath, const QString &retainedPath);
QVariantMap prepare(const QString &source, const QString &cachePath, int maximumWidth, int maximumHeight);

} // namespace WallpaperImageCache
