#include "clipboardthumbnails.h"

#include "clipboardimageprovider.h"

#include <QLoggingCategory>
#include <QQmlEngine>

Q_LOGGING_CATEGORY(logClipboardThumbnails, "ateria.clipboard.thumbnails", QtWarningMsg)

ClipboardThumbnails::ClipboardThumbnails(QObject *parent)
    : QObject(parent)
{
}

QString ClipboardThumbnails::imageSource(const QString &id) const
{
    if (!m_active)
        return {};

    bool ok = false;
    const qint64 entryId = id.toLongLong(&ok);
    if (!ok || entryId <= 0)
        return {};

    // The provider is registered when the panel becomes active. Avoid doing
    // registration as a side effect of a QML binding.
    if (m_provider == nullptr)
        return {};

    return QStringLiteral("image://ateria-clipboard/%1").arg(entryId);
}

void ClipboardThumbnails::setActive(bool active)
{
    if (m_active == active)
        return;

    m_active = active;
    if (active) {
        ensureProvider();
        return;
    }

    if (m_provider != nullptr)
        m_provider->clearCache();
}

void ClipboardThumbnails::clear()
{
    if (m_provider != nullptr)
        m_provider->clearCache();
}

void ClipboardThumbnails::ensureProvider()
{
    if (m_provider != nullptr)
        return;

    QQmlEngine *engine = qmlEngine(this);
    if (engine == nullptr) {
        qCWarning(logClipboardThumbnails)
            << "No QML engine available to register the clipboard image provider";
        return;
    }

    m_provider = new ClipboardImageProvider;
    engine->addImageProvider(QStringLiteral("ateria-clipboard"), m_provider);
}
