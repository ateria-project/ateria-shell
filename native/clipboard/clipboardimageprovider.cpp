#include "clipboardimageprovider.h"

#include <QBuffer>
#include <QDebug>
#include <QImageReader>
#include <QLoggingCategory>
#include <QMutexLocker>
#include <QProcess>

namespace {
// The panel renders previews in an 88x56 box. Keep enough pixels for a 2x
// display without decoding full screenshots.
constexpr int ThumbnailWidth = 256;
constexpr int ThumbnailHeight = 160;
constexpr int DecodeTimeoutMs = 5000;
// Refuse decompression bombs before QImage allocates the full bitmap.
constexpr qint64 MaximumSourcePixels = 64LL * 1024 * 1024;
}

Q_LOGGING_CATEGORY(logClipboard, "ateria.clipboard", QtWarningMsg)

ClipboardImageProvider::ClipboardImageProvider()
    : QQuickImageProvider(QQuickImageProvider::Image)
{
}

QImage ClipboardImageProvider::requestImage(const QString &id, QSize *size, const QSize &requestedSize)
{
    Q_UNUSED(requestedSize);

    bool ok = false;
    const qint64 entryId = id.toLongLong(&ok);
    if (!ok || entryId <= 0) {
        if (size)
            *size = QSize();
        return {};
    }

    {
        const QMutexLocker locker(&m_cacheMutex);
        if (const QImage *cached = m_cache.object(entryId)) {
            if (size)
                *size = cached->size();
            return *cached;
        }
        if (m_failed.contains(entryId)) {
            if (size)
                *size = QSize();
            return {};
        }
    }

    const QImage image = decode(entryId);
    if (image.isNull()) {
        const QMutexLocker locker(&m_cacheMutex);
        m_failed.insert(entryId);
        if (size)
            *size = QSize();
        return {};
    }

    {
        const QMutexLocker locker(&m_cacheMutex);
        m_cache.insert(entryId, new QImage(image), int(image.sizeInBytes()));
        if (size)
            *size = image.size();
    }

    return image;
}

QImage ClipboardImageProvider::decode(qint64 id)
{
    const QMutexLocker decodeLocker(&m_decodeMutex);

    // Another request may have filled the cache while this one waited.
    {
        const QMutexLocker cacheLocker(&m_cacheMutex);
        if (const QImage *cached = m_cache.object(id))
            return *cached;
        if (m_failed.contains(id))
            return {};
    }

    QProcess process;
    process.setProgram(QStringLiteral("cliphist"));
    process.setArguments({QStringLiteral("decode"), QString::number(id)});
    process.setProcessChannelMode(QProcess::SeparateChannels);
    process.start();

    if (!process.waitForStarted(2000)) {
        qCWarning(logClipboard).noquote()
            << "Could not start cliphist:" << process.errorString();
        return {};
    }

    if (!process.waitForFinished(DecodeTimeoutMs)) {
        process.kill();
        process.waitForFinished();
        qCWarning(logClipboard) << "Timed out decoding clipboard entry" << id;
        return {};
    }

    if (process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0) {
        const QString errorOutput = QString::fromLocal8Bit(process.readAllStandardError()).trimmed();
        qCWarning(logClipboard).noquote()
            << "cliphist decode failed for entry" << id << "with code"
            << process.exitCode() << errorOutput;
        return {};
    }

    QByteArray data = process.readAllStandardOutput();
    if (data.isEmpty())
        return {};

    QBuffer buffer(&data);
    if (!buffer.open(QIODevice::ReadOnly))
        return {};

    QImageReader reader(&buffer);
    reader.setAutoTransform(true);

    const QSize limit(ThumbnailWidth, ThumbnailHeight);
    const QSize original = reader.size();
    if (original.isValid()) {
        if (qint64(original.width()) * original.height() > MaximumSourcePixels) {
            qCWarning(logClipboard) << "Clipboard image is too large to preview for entry" << id
                                    << original;
            return {};
        }

        // Only ask the decoder to scale down. QSize::scaled() would enlarge a
        // small clipboard image up to the limit.
        if (original.width() > limit.width() || original.height() > limit.height()) {
            const QSize scaled = original.scaled(limit, Qt::KeepAspectRatio);
            if (scaled.isValid() && scaled != original)
                reader.setScaledSize(scaled);
        }
    }

    QImage image = reader.read();
    if (image.isNull()) {
        qCWarning(logClipboard).noquote()
            << "Unsupported clipboard image for entry" << id << reader.errorString();
        return {};
    }

    if (image.width() > limit.width() || image.height() > limit.height())
        image = image.scaled(limit, Qt::KeepAspectRatio, Qt::SmoothTransformation);

    return image.convertToFormat(QImage::Format_ARGB32_Premultiplied);
}

void ClipboardImageProvider::clearCache()
{
    const QMutexLocker locker(&m_cacheMutex);
    m_cache.clear();
    m_failed.clear();
}
