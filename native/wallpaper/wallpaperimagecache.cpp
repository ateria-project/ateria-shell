#include "wallpaperimagecache.h"

#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QImage>
#include <QImageReader>
#include <QImageWriter>
#include <QSaveFile>

#include <sys/stat.h>

#include <algorithm>
#include <cmath>

namespace WallpaperImageCache {

namespace {

// The cache is display-sized and local, so a moderate zlib level is a better
// trade-off than the slowest setting. It keeps wallpaper preparation fast
// without producing meaningfully large files.
constexpr int PngCompression = 6;

bool isNonemptyFile(const QString &path)
{
    const QFileInfo info(path);
    return info.isFile() && info.size() > 0;
}

qint64 modifiedNanoseconds(const QString &path)
{
    struct stat metadata {};
    const QByteArray encodedPath = QFile::encodeName(path);
    if (::stat(encodedPath.constData(), &metadata) != 0)
        return 0;
    return static_cast<qint64>(metadata.st_mtim.tv_sec) * 1'000'000'000
        + static_cast<qint64>(metadata.st_mtim.tv_nsec);
}

} // namespace

QSize targetDimensions(int width, int height, int maximumWidth, int maximumHeight, bool even)
{
    if (width < 1 || height < 1)
        return {};

    const double scale = std::min(1.0,
                                  std::max(static_cast<double>(maximumWidth) / width,
                                           static_cast<double>(maximumHeight) / height));
    if (even) {
        return {std::max(2, static_cast<int>(width * scale) / 2 * 2),
                std::max(2, static_cast<int>(height * scale) / 2 * 2)};
    }
    return {std::max(1, static_cast<int>(std::ceil(width * scale))),
            std::max(1, static_cast<int>(std::ceil(height * scale)))};
}

QString digest(const QStringList &fields)
{
    QCryptographicHash hash(QCryptographicHash::Sha256);
    for (qsizetype index = 0; index < fields.size(); ++index) {
        if (index > 0)
            hash.addData(QByteArrayView("\0", 1));
        hash.addData(fields.at(index).toUtf8());
    }
    return QString::fromLatin1(hash.result().toHex());
}

QString imageIdentity(const QString &path, qint64 size, qint64 modified, int width, int height)
{
    return digest({path,
                   QString::number(size),
                   QString::number(modified),
                   QString::number(width),
                   QString::number(height),
                   QString::number(Version)});
}

QString thumbnailIdentity(const QString &path, qint64 size, qint64 modified)
{
    return digest({path,
                   QString::number(size),
                   QString::number(modified),
                   QString::number(ThumbnailWidth),
                   QString::number(ThumbnailVersion)});
}

void removeMatchingFiles(const QString &directory, const QStringList &filters)
{
    QDir dir(directory);
    const QFileInfoList files = dir.entryInfoList(filters, QDir::Files | QDir::NoSymLinks);
    for (const QFileInfo &file : files)
        QFile::remove(file.absoluteFilePath());
}

void cleanup(const QString &cachePath, const QString &retainedPath)
{
    QDir dir(cachePath);
    removeMatchingFiles(cachePath, {QStringLiteral("*.partial.*")});
    QFileInfoList files = dir.entryInfoList({QStringLiteral("*.png")},
                                            QDir::Files | QDir::NoSymLinks,
                                            QDir::Time);
    if (!retainedPath.isEmpty()) {
        const auto retained = std::find_if(files.begin(), files.end(), [&](const QFileInfo &file) {
            return file.absoluteFilePath() == retainedPath;
        });
        if (retained != files.end())
            std::rotate(files.begin(), retained, retained + 1);
    }
    for (qsizetype index = Limit; index < files.size(); ++index)
        QFile::remove(files.at(index).absoluteFilePath());
}

QVariantMap prepare(const QString &source, const QString &cachePath, int maximumWidth, int maximumHeight)
{
    QVariantMap result;
    const QFileInfo sourceInfo(source);
    if (!sourceInfo.isFile()) {
        result.insert(QStringLiteral("error"),
                      QCoreApplication::translate("WallpaperManager",
                                                  "The wallpaper image no longer exists."));
        return result;
    }

    QImageReader metadataReader(source);
    metadataReader.setAutoTransform(true);
    QSize sourceSize = metadataReader.size();
    if (!sourceSize.isValid()) {
        result.insert(QStringLiteral("error"), metadataReader.errorString());
        return result;
    }

    const auto transformation = metadataReader.transformation();
    const bool rotated = transformation == QImageIOHandler::TransformationRotate90
        || transformation == QImageIOHandler::TransformationRotate270
        || transformation == QImageIOHandler::TransformationMirrorAndRotate90
        || transformation == QImageIOHandler::TransformationFlipAndRotate90;
    if (rotated)
        sourceSize.transpose();

    const QSize target = targetDimensions(sourceSize.width(),
                                          sourceSize.height(),
                                          maximumWidth,
                                          maximumHeight,
                                          false);
    result.insert(QStringLiteral("sourceWidth"), sourceSize.width());
    result.insert(QStringLiteral("sourceHeight"), sourceSize.height());
    result.insert(QStringLiteral("targetWidth"), target.width());
    result.insert(QStringLiteral("targetHeight"), target.height());

    if (target == sourceSize) {
        cleanup(cachePath, {});
        result.insert(QStringLiteral("playbackPath"), source);
        result.insert(QStringLiteral("generated"), false);
        return result;
    }

    QDir().mkpath(cachePath);
    const QString identity = imageIdentity(source,
                                           sourceInfo.size(),
                                           modifiedNanoseconds(source),
                                           target.width(),
                                           target.height());
    const QString targetPath = QDir(cachePath).filePath(identity + QStringLiteral(".png"));
    if (isNonemptyFile(targetPath)) {
        QFile cached(targetPath);
        if (cached.open(QIODevice::ReadOnly)) {
            cached.setFileTime(QDateTime::currentDateTime(), QFileDevice::FileModificationTime);
            cached.close();
        }
        cleanup(cachePath, targetPath);
        result.insert(QStringLiteral("playbackPath"), targetPath);
        result.insert(QStringLiteral("generated"), true);
        return result;
    }

    QImageReader reader(source);
    reader.setAutoTransform(true);
    QSize decodeTarget = target;
    if (rotated)
        decodeTarget.transpose();
    reader.setScaledSize(decodeTarget);
    QImage image = reader.read();
    if (image.isNull()) {
        result.insert(QStringLiteral("error"), reader.errorString());
        return result;
    }
    if (image.size() != target)
        image = image.scaled(target, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);

    QSaveFile output(targetPath);
    if (!output.open(QIODevice::WriteOnly)) {
        result.insert(QStringLiteral("error"), output.errorString());
        return result;
    }
    QImageWriter writer(&output, "png");
    writer.setCompression(PngCompression);
    if (!writer.write(image) || !output.commit()) {
        result.insert(QStringLiteral("error"),
                      writer.errorString().isEmpty() ? output.errorString() : writer.errorString());
        return result;
    }

    cleanup(cachePath, targetPath);
    result.insert(QStringLiteral("playbackPath"), targetPath);
    result.insert(QStringLiteral("generated"), true);
    return result;
}

} // namespace WallpaperImageCache
