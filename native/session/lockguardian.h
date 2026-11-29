#pragma once

#include <QObject>
#include <QString>
#include <QTimer>
#include <QtQmlIntegration>

/*
 * Owns the detached lock guardian for the built-in session lock.
 *
 * A WlSessionLock survives a quickshell crash as a solid-colour lock, so the
 * session cannot be recovered from inside the shell. LockGuardian starts
 * ateria-lock-guard once the compositor lock is secure. The helper watches the
 * shell PID and this object's heartbeat; if the shell dies or stops responding,
 * it hands the lock to an external locker instead of leaving a dead surface.
 */
class LockGuardian : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(bool active READ active NOTIFY activeChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    explicit LockGuardian(QObject *parent = nullptr);
    ~LockGuardian() override;

    bool active() const;
    QString lastError() const;

    // Clears state left behind by an earlier shell instance. Called on startup
    // so an old helper cannot take over after a manual restart.
    Q_INVOKABLE void prepare();

    // Starts the guardian for an already secure compositor lock. `lockerCommand`
    // may be empty; the guardian then leaves the session locked and logs the
    // failure if the shell disappears.
    Q_INVOKABLE bool begin(const QString &lockerCommand, int timeoutMs = 15000);

    // Marks the lock as finished and lets the helper exit.
    Q_INVOKABLE void stop();

signals:
    void activeChanged();
    void lastErrorChanged();

private:
    void updateHeartbeat();
    void setLastError(const QString &message);

    QTimer m_heartbeat;
    QString m_token;
    QString m_locker;
    int m_timeoutMs = 15000;
    bool m_active = false;
    QString m_lastError;
};
