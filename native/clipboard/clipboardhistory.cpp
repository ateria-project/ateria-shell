#include "clipboardhistory.h"

#include <QClipboard>
#include <QGuiApplication>
#include <QImage>
#include <QMimeData>

ClipboardHistory::ClipboardHistory(QObject *parent)
    : QObject(parent)
    , m_available(m_store.available())
{
    if (qGuiApp != nullptr) {
        m_clipboard = QGuiApplication::clipboard();
        if (m_clipboard != nullptr) {
            m_connection = connect(m_clipboard, &QClipboard::dataChanged,
                                   this, &ClipboardHistory::onClipboardChanged);
        }
    }
}

ClipboardHistory::~ClipboardHistory()
{
    if (m_clipboard != nullptr && m_connection)
        disconnect(m_connection);
}

QVariantList ClipboardHistory::entries() const
{
    return m_store.entries();
}

bool ClipboardHistory::captureEnabled() const
{
    return m_captureEnabled;
}

void ClipboardHistory::setCaptureEnabled(bool enabled)
{
    if (m_captureEnabled == enabled)
        return;

    m_captureEnabled = enabled;
    emit captureEnabledChanged();
}

bool ClipboardHistory::capturing() const
{
    return m_captureEnabled && m_clipboard != nullptr;
}

bool ClipboardHistory::available() const
{
    return m_available;
}

QString ClipboardHistory::lastError() const
{
    return m_lastError;
}

bool ClipboardHistory::copy(qint64 id)
{
    const std::optional<ClipboardEntry> entry = m_store.entry(id);
    if (!entry || m_clipboard == nullptr)
        return false;

    // Setting the clipboard makes it emit dataChanged. Suppress the capture
    // for that change, then raise the entry ourselves.
    m_suppressCapture = true;
    if (entry->kind == QStringLiteral("image")) {
        QImage image;
        if (!image.load(m_store.imagePath(id))) {
            m_suppressCapture = false;
            emit operationFailed(QStringLiteral("copy"),
                                 QStringLiteral("The clipboard image could not be read."));
            return false;
        }
        m_clipboard->setImage(image);
    } else {
        m_clipboard->setText(entry->text);
    }
    m_suppressCapture = false;

    if (m_store.touch(id))
        emit entriesChanged();
    refreshState(QStringLiteral("copy"));
    emit entryCopied(id);
    return true;
}

bool ClipboardHistory::remove(qint64 id)
{
    if (!m_store.remove(id))
        return false;

    refreshState(QStringLiteral("delete"));
    emit entriesChanged();
    emit entryDeleted(id);
    return true;
}

void ClipboardHistory::clear()
{
    m_store.clear();
    refreshState(QStringLiteral("clear"));
    emit entriesChanged();
    emit historyCleared();
}

void ClipboardHistory::setStoreDirectory(const QString &directory)
{
    m_store = ClipboardStore(directory);
    m_available = m_store.available();
    m_lastError.clear();
    emit entriesChanged();
    emit availableChanged();
    emit lastErrorChanged();
}

void ClipboardHistory::onClipboardChanged()
{
    if (!m_captureEnabled || m_suppressCapture || m_clipboard == nullptr)
        return;

    const QMimeData *mime = m_clipboard->mimeData(QClipboard::Clipboard);
    if (mime == nullptr)
        return;

    bool changed = false;
    if (mime->hasImage() || mime->hasFormat(QStringLiteral("image/png"))) {
        const QByteArray png = mime->data(QStringLiteral("image/png"));
        if (!png.isEmpty()) {
            // Most applications already provide PNG; store it as-is.
            changed = m_store.addImageData(png);
        } else {
            const QImage image = qvariant_cast<QImage>(mime->imageData());
            if (!image.isNull())
                changed = m_store.addImage(image);
        }
    } else if (mime->hasText()) {
        changed = m_store.addText(mime->text());
    }

    if (!changed)
        return;

    refreshState(QStringLiteral("capture"));
    emit entriesChanged();
}

void ClipboardHistory::refreshState(const QString &operation)
{
    const QString error = m_store.lastError();
    const bool available = m_store.available();

    if (error != m_lastError) {
        m_lastError = error;
        emit lastErrorChanged();
    }
    if (available != m_available) {
        m_available = available;
        emit availableChanged();
    }
    if (!error.isEmpty())
        emit operationFailed(operation, error);
}
