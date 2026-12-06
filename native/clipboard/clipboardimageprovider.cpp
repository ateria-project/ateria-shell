#include "clipboardimageprovider.h"

#include <QBuffer>
#include <QDebug>
#include <QFutureWatcher>
#include <QImageReader>
#include <QLoggingCategory>
#include <QMutexLocker>
#include <QPointer>
#include <QProcess>
#include <QQuickTextureFactory>
#include <QTimer>
#include <QtConcurrentRun>

#include <utility>

namespace {
// The panel renders previews in an 88x56 box. Keep enough pixels for a 2x
// display without decoding full screenshots.
constexpr int ThumbnailWidth = 256;
constexpr int ThumbnailHeight = 160;
constexpr int DecodeTimeoutMs = 5000;
// Refuse decompression bombs before QImage allocates the full bitmap.
constexpr qint64 MaximumSourcePixels = 64LL * 1024 * 1024;

QString invalidEntryError()
{
    return QStringLiteral("Invalid clipboard entry.");
}

QString failedEntryError()
{
    return QStringLiteral("Clipboard image could not be decoded.");
}
} // namespace

Q_LOGGING_CATEGORY(logClipboard, "ateria.clipboard", QtWarningMsg)

class ClipboardImageResponse : public QQuickImageResponse
{
    Q_OBJECT

public:
    explicit ClipboardImageResponse(const QImage &image)
        : m_image(image)
        , m_preloaded(true)
    {
    }

    explicit ClipboardImageResponse(const QString &error)
        : m_error(error)
        , m_preloaded(true)
    {
    }

    ClipboardImageResponse(ClipboardImageProvider *provider, qint64 id, quint64 generation)
        : m_provider(provider)
        , m_id(id)
        , m_generation(generation)
    {
    }

    ~ClipboardImageResponse() override
    {
        m_watcher.disconnect(this);
    }

    QQuickTextureFactory *textureFactory() const override
    {
        return m_image.isNull() ? nullptr : QQuickTextureFactory::textureFactoryForImage(m_image);
    }

    QString errorString() const override
    {
        return m_error;
    }

    void cancel() override
    {
        if (m_finished)
            return;

        m_finished = true;
        m_watcher.disconnect(this);
        emit finished();
    }

    void begin()
    {
        if (m_preloaded) {
            QTimer::singleShot(0, this, [this] {
                if (!m_finished) {
                    m_finished = true;
                    emit finished();
                }
            });
            return;
        }

        if (m_provider.isNull()) {
            finishWithError(failedEntryError());
            return;
        }

        QObject::connect(&m_watcher, &QFutureWatcher<QImage>::finished, this, [this] {
            if (m_finished)
                return;

            const QImage image = m_watcher.result();
            if (m_provider.isNull() || m_provider->generation() != m_generation) {
                finishWithError(failedEntryError());
                return;
            }

            if (image.isNull()) {
                m_provider->markFailed(m_id);
                finishWithError(failedEntryError());
                return;
            }

            m_provider->storeImage(m_id, image);
            m_image = image;
            m_finished = true;
            emit finished();
        });

        ClipboardImageProvider *provider = m_provider.data();
        const qint64 id = m_id;
        const quint64 generation = m_generation;
        m_watcher.setFuture(QtConcurrent::run(provider->pool(), [provider, id, generation] {
            return provider->decode(id, generation);
        }));
    }

private:
    void finishWithError(const QString &error)
    {
        if (m_finished)
            return;

        m_error = error;
        m_finished = true;
        emit finished();
    }

    QPointer<ClipboardImageProvider> m_provider;
    qint64 m_id = 0;
    quint64 m_generation = 0;
    QImage m_image;
    QString m_error;
    QFutureWatcher<QImage> m_watcher;
    bool m_preloaded = false;
    bool m_finished = false;
};

ClipboardImageProvider::ClipboardImageProvider(QString cliphistProgram)
    : m_cliphistProgram(std::move(cliphistProgram))
{
    m_pool.setMaxThreadCount(WorkerThreads);
    m_pool.setExpiryTimeout(30000);
}

QQuickImageResponse *ClipboardImageProvider::requestImageResponse(const QString &id,
                                                                  const QSize &requestedSize)
{
    Q_UNUSED(requestedSize);

    ClipboardImageResponse *response = nullptr;

    bool ok = false;
    const qint64 entryId = id.toLongLong(&ok);
    if (!ok || entryId <= 0) {
        response = new ClipboardImageResponse(invalidEntryError());
    } else {
        const QImage cached = cachedImage(entryId);
        if (!cached.isNull()) {
            response = new ClipboardImageResponse(cached);
        } else if (failed(entryId)) {
            response = new ClipboardImageResponse(failedEntryError());
        } else {
            response = new ClipboardImageResponse(this, entryId, generation());
        }
    }

    response->begin();
    return response;
}

QImage ClipboardImageProvider::decode(qint64 id, quint64 generation) const
{
    {
        const QMutexLocker locker(&m_cacheMutex);
        if (m_generation != generation)
            return {};
        if (const QImage *cached = m_cache.object(id))
            return *cached;
        if (m_failed.contains(id))
            return {};
    }

    QProcess process;
    process.setProgram(m_cliphistProgram);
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

QThreadPool *ClipboardImageProvider::pool()
{
    return &m_pool;
}

QString ClipboardImageProvider::cliphistProgram() const
{
    return m_cliphistProgram;
}

quint64 ClipboardImageProvider::generation() const
{
    const QMutexLocker locker(&m_cacheMutex);
    return m_generation;
}

QImage ClipboardImageProvider::cachedImage(qint64 id) const
{
    const QMutexLocker locker(&m_cacheMutex);
    if (const QImage *cached = m_cache.object(id))
        return *cached;
    return {};
}

bool ClipboardImageProvider::failed(qint64 id) const
{
    const QMutexLocker locker(&m_cacheMutex);
    return m_failed.contains(id);
}

void ClipboardImageProvider::storeImage(qint64 id, const QImage &image)
{
    if (image.isNull())
        return;

    const QMutexLocker locker(&m_cacheMutex);
    m_cache.insert(id, new QImage(image), int(image.sizeInBytes()));
}

void ClipboardImageProvider::markFailed(qint64 id)
{
    const QMutexLocker locker(&m_cacheMutex);
    m_failed.insert(id);
}

void ClipboardImageProvider::clearCache()
{
    const QMutexLocker locker(&m_cacheMutex);
    ++m_generation;
    m_cache.clear();
    m_failed.clear();
}

#include "clipboardimageprovider.moc"
