#pragma once

#include <QObject>
#include <QString>
#include <QtQmlIntegration>

class ClipboardImageProvider;

// QML-facing entry point for clipboard thumbnails. Activating it registers an
// in-memory image provider with the QML engine, so no cache files or external
// image tools are involved.
class ClipboardThumbnails : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit ClipboardThumbnails(QObject *parent = nullptr);

    Q_INVOKABLE QString imageSource(const QString &id) const;
    Q_INVOKABLE void setActive(bool active);
    Q_INVOKABLE void clear();

private:
    void ensureProvider();

    ClipboardImageProvider *m_provider = nullptr;
    bool m_active = false;
};
