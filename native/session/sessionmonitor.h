#pragma once

#include <QObject>
#include <QString>
#include <QVariantMap>
#include <QtQmlIntegration>

class QDBusServiceWatcher;

/*
 * Mirrors the current systemd-logind session. The shell uses this to react to
 * external lock requests (for example `loginctl lock-session`) and to keep
 * applications informed through the session's LockedHint property.
 *
 * Initialization and LockedHint writes are asynchronous; no synchronous D-Bus
 * call runs during singleton construction.
 */
class SessionMonitor : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
    Q_PROPERTY(bool lockedHint READ lockedHint NOTIFY lockedHintChanged)
    Q_PROPERTY(bool sleeping READ sleeping NOTIFY sleepingChanged)
    Q_PROPERTY(QString userName READ userName CONSTANT)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    explicit SessionMonitor(QObject *parent = nullptr);
    ~SessionMonitor() override;

    bool available() const;
    bool lockedHint() const;
    bool sleeping() const;
    QString userName() const;
    QString lastError() const;

    Q_INVOKABLE bool initialize();
    Q_INVOKABLE bool setLockedHint(bool locked);
    Q_INVOKABLE QString findExecutable(const QString &name) const;

signals:
    void availableChanged();
    void lockedHintChanged();
    void sleepingChanged();
    void lastErrorChanged();
    void lockRequested();
    void prepareForSleep(bool sleeping);

private slots:
    void handleLock();
    void handleUnlock();
    void handlePrepareForSleep(bool sleeping);
    void handlePropertiesChanged(const QString &interfaceName,
                                 const QVariantMap &changedProperties,
                                 const QStringList &invalidatedProperties);

private:
    void resolveSession();
    bool connectSessionSignals();
    void disconnectSessionSignals();
    void disconnectManagerSignals();
    void readLockedHint();

    void setAvailable(bool available);
    void setLockedHintValue(bool locked);
    void setSleeping(bool sleeping);
    void setError(const QString &message);

    bool m_available = false;
    bool m_lockedHint = false;
    bool m_sleeping = false;
    bool m_resolving = false;
    bool m_managerConnected = false;
    quint64 m_resolveGeneration = 0;
    QString m_userName;
    QString m_lastError;
    QString m_sessionPath;
    QDBusServiceWatcher *m_watcher = nullptr;
};
