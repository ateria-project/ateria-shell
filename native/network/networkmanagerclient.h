#pragma once

#include <QList>
#include <QObject>
#include <QPair>
#include <QString>


// GLib's public `signals` member collides with Qt's keyword macro.
#ifdef signals
#define ATERIA_RESTORE_QT_SIGNALS_KEYWORD
#undef signals
#endif
extern "C" {
#include <NetworkManager.h>
}
#ifdef ATERIA_RESTORE_QT_SIGNALS_KEYWORD
#define signals Q_SIGNALS
#undef ATERIA_RESTORE_QT_SIGNALS_KEYWORD
#endif

/*
 * Owns the NMClient lifecycle and the low-level GObject signal subscriptions.
 * WifiManager consumes this as a change source, not as a client factory.
 */
class NetworkManagerClient : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool ready READ ready NOTIFY readyChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    explicit NetworkManagerClient(QObject *parent = nullptr);
    ~NetworkManagerClient() override;

    bool ready() const;
    QString lastError() const;
    NMClient *client() const;

    void initialize();
    void setSelectedDevice(NMDeviceWifi *device);

signals:
    void readyChanged();
    void lastErrorChanged();
    void changed();

private:
    static void handleReady(GObject *source, GAsyncResult *result, gpointer userData);
    static void handleClientChanged(GObject *object, GParamSpec *property, gpointer userData);
    static void handleObjectChanged(GObject *object, gpointer userData);
    static void handleObjectArgumentChanged(GObject *object, gpointer argument, gpointer userData);

    void connectClientSignals();
    void reconnectObjectSignals(NMDeviceWifi *selectedDevice);
    void clearObjectSignals();
    void setLastError(const QString &message);

    NMClient *m_client = nullptr;
    GCancellable *m_cancellable = nullptr;
    bool m_initializing = false;
    QString m_lastError;
    QList<QPair<GObject *, gulong>> m_clientSignalHandlers;
    QList<QPair<GObject *, gulong>> m_objectSignalHandlers;
};
