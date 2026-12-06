#pragma once

#include <QString>
#include <QStringList>
#include <QVariantList>

// Wallpaper source classification and scan-list normalization.
namespace WallpaperSources {

bool isVideo(const QString &source);
bool isImage(const QString &source);
QString localPath(const QString &source);
QStringList uniqueVideoSources(const QVariantList &sources);

} // namespace WallpaperSources
