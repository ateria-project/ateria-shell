#pragma once

#include <QCache>
#include <QImage>
#include <QMutex>
#include <QQuickAsyncImageProvider>
#include <QSet>
#include <QThreadPool>

class ClipboardImageResponse;

// Decodes cliphist image entries in memory. Decoding runs on a small worker
// pool so the QML image-loading thread is never blocked by cliphist.
class ClipboardImageProvider : public QQuickAsyncImageProvider
{
    Q_OBJECT

public:
    explicit ClipboardImageProvider(QString cliphistProgram = QStringLiteral("cliphist"));

    QQuickImageResponse *requestImageResponse(const QString &id,
                                              const QSize &requestedSize) override;

    void clearCache();

    QThreadPool *pool();
    QString cliphistProgram() const;
    quint64 generation() const;

    QImage cachedImage(qint64 id) const;
    bool failed(qint64 id) const;
    void storeImage(qint64 id, const QImage &image);
    void markFailed(qint64 id);
    QImage decode(qint64 id, quint64 generation) const;

private:
    static constexpr int CacheBudgetBytes = 16 * 1024 * 1024;
    static constexpr int WorkerThreads = 2;

    mutable QMutex m_cacheMutex;
    QCache<qint64, QImage> m_cache{CacheBudgetBytes};
    QSet<qint64> m_failed;
    QString m_cliphistProgram;
    QThreadPool m_pool;
    quint64 m_generation = 0;
};
