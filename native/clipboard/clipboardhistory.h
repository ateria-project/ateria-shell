#pragma once

#include "clipboardstore.h"

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QtQmlIntegration>

class QClipboard;

// Owns the clipboard history and watches the Wayland clipboard. This replaces
// the cliphist/wl-clipboard process pair: capture, copy, delete and clear all
// happen in-process.
class ClipboardHistory : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QVariantList entries READ entries NOTIFY entriesChanged)
    Q_PROPERTY(bool captureEnabled READ captureEnabled WRITE setCaptureEnabled NOTIFY captureEnabledChanged)
    Q_PROPERTY(bool capturing READ capturing NOTIFY captureEnabledChanged)
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    explicit ClipboardHistory(QObject *parent = nullptr);
    ~ClipboardHistory() override;

    QVariantList entries() const;
    bool captureEnabled() const;
    void setCaptureEnabled(bool enabled);
    bool capturing() const;
    bool available() const;
    QString lastError() const;

    Q_INVOKABLE bool copy(qint64 id);
    Q_INVOKABLE bool remove(qint64 id);
    Q_INVOKABLE void clear();

    // Test hook: swap the backing directory after construction.
    void setStoreDirectory(const QString &directory);

signals:
    void entriesChanged();
    void captureEnabledChanged();
    void availableChanged();
    void lastErrorChanged();
    void entryCopied(qint64 id);
    void entryDeleted(qint64 id);
    void historyCleared();
    void operationFailed(const QString &operation, const QString &message);

private:
    void onClipboardChanged();
    void refreshState(const QString &operation);

    ClipboardStore m_store;
    QClipboard *m_clipboard = nullptr;
    QMetaObject::Connection m_connection;
    bool m_captureEnabled = false;
    bool m_available = true;
    QString m_lastError;
    bool m_suppressCapture = false;
};
