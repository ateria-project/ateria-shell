#pragma once

#include <QElapsedTimer>
#include <QObject>
#include <QString>
#include <QTimer>

typedef struct _GCancellable GCancellable;

/*
 * Owns the lifecycle of one Wi-Fi operation: cancellation, timeout, generation
 * and activation grace period. WifiManager still performs the libnm calls; this
 * class is the single source of truth for "is an operation still current?".
 */
class WifiOperationController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString currentOperation READ currentOperation NOTIFY currentOperationChanged)
    Q_PROPERTY(QString pendingNetworkId READ pendingNetworkId NOTIFY pendingChanged)
    Q_PROPERTY(QString pendingSsid READ pendingSsid NOTIFY pendingChanged)

public:
    explicit WifiOperationController(QObject *parent = nullptr);
    ~WifiOperationController() override;

    bool busy() const;
    QString currentOperation() const;
    QString pendingNetworkId() const;
    QString pendingSsid() const;

    GCancellable *cancellable() const;
    quint64 generation() const;
    bool isCurrent(quint64 generation) const;
    bool activationAccepted() const;
    const QElapsedTimer &activationElapsed() const;

    bool begin(const QString &operation, const QString &networkId, const QString &ssid);
    void finish();
    void fail(const QString &message);
    void cancel();
    void markActivationAccepted();

signals:
    void busyChanged();
    void currentOperationChanged();
    void pendingChanged();
    void failed(QString operation, QString message);
    void activationCheckRequested();

private:
    void releaseCancellable();

    QTimer m_timeout;
    QTimer m_activationCheck;
    GCancellable *m_cancellable = nullptr;
    QElapsedTimer m_activationElapsed;
    bool m_busy = false;
    bool m_activationAccepted = false;
    quint64 m_generation = 0;
    QString m_currentOperation;
    QString m_pendingNetworkId;
    QString m_pendingSsid;
};
