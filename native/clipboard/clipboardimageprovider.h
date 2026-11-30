#pragma once

#include <QCache>
#include <QImage>
#include <QMutex>
#include <QQuickImageProvider>
#include <QSet>

// Decodes cliphist image entries in memory. Nothing is written to disk.
// Requests arrive on QML's image-loading thread, so the cache is guarded.
class ClipboardImageProvider : public QQuickImageProvider
{
public:
    ClipboardImageProvider();

    QImage requestImage(const QString &id, QSize *size, const QSize &requestedSize) override;

    void clearCache();

private:
    QImage decode(qint64 id);

    static constexpr int CacheBudgetBytes = 16 * 1024 * 1024;

    mutable QMutex m_cacheMutex;
    // Serialise cliphist + image decoding so scrolling through many image
    // entries cannot start an unbounded number of decodes at once.
    QMutex m_decodeMutex;
    QCache<qint64, QImage> m_cache{CacheBudgetBytes};
    QSet<qint64> m_failed;
};
