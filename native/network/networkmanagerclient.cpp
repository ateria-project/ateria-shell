#include "networkmanagerclient.h"

#include <QLoggingCategory>

Q_LOGGING_CATEGORY(logNetworkManagerClient, "ateria.network", QtWarningMsg)

namespace {

QString errorMessage(GError *error, const QString &fallback)
{
    if (!error)
        return fallback;
    const QString message = QString::fromUtf8(error->message).trimmed();
    return message.isEmpty() ? fallback : message;
}

} // namespace

NetworkManagerClient::NetworkManagerClient(QObject *parent)
    : QObject(parent)
{
    initialize();
}

NetworkManagerClient::~NetworkManagerClient()
{
    if (m_cancellable) {
        g_cancellable_cancel(m_cancellable);
        g_object_unref(m_cancellable);
        m_cancellable = nullptr;
    }

    clearObjectSignals();
    for (const auto &[object, handler] : std::as_const(m_clientSignalHandlers))
        g_signal_handler_disconnect(object, handler);
    m_clientSignalHandlers.clear();

    if (m_client) {
        g_object_unref(m_client);
        m_client = nullptr;
    }
}

bool NetworkManagerClient::ready() const
{
    return m_client != nullptr;
}

QString NetworkManagerClient::lastError() const
{
    return m_lastError;
}

NMClient *NetworkManagerClient::client() const
{
    return m_client;
}

void NetworkManagerClient::initialize()
{
    if (m_client || m_initializing)
        return;
    m_initializing = true;
    if (m_cancellable)
        g_object_unref(m_cancellable);
    m_cancellable = g_cancellable_new();
    nm_client_new_async(m_cancellable, &NetworkManagerClient::handleReady, this);
}

void NetworkManagerClient::handleReady(GObject *source, GAsyncResult *result, gpointer userData)
{
    Q_UNUSED(source)
    GError *error = nullptr;
    NMClient *client = nm_client_new_finish(result, &error);
    if (g_error_matches(error, G_IO_ERROR, G_IO_ERROR_CANCELLED)) {
        g_clear_error(&error);
        if (client)
            g_object_unref(client);
        return;
    }

    auto *self = static_cast<NetworkManagerClient *>(userData);
    self->m_initializing = false;
    if (self->m_cancellable) {
        g_object_unref(self->m_cancellable);
        self->m_cancellable = nullptr;
    }

    if (!client) {
        self->setLastError(errorMessage(error, QStringLiteral("The Wi-Fi service could not be started.")));
        g_clear_error(&error);
        return;
    }

    if (self->m_client) {
        self->clearObjectSignals();
        for (const auto &[object, handler] : std::as_const(self->m_clientSignalHandlers))
            g_signal_handler_disconnect(object, handler);
        self->m_clientSignalHandlers.clear();
        g_object_unref(self->m_client);
    }

    self->m_client = client;
    self->connectClientSignals();
    self->setLastError({});
    emit self->readyChanged();
    emit self->changed();
}

void NetworkManagerClient::connectClientSignals()
{
    if (!m_client)
        return;

    auto connectSignal = [this](GObject *object, const char *signal, GCallback callback) {
        if (!object)
            return;
        const gulong handler = g_signal_connect(object, signal, callback, this);
        if (handler == 0)
            return;
        g_object_ref(object);
        m_clientSignalHandlers.append({ object, handler });
    };
    auto connectNotify = [this, &connectSignal](GObject *object, const char *property) {
        connectSignal(object, property, G_CALLBACK(NetworkManagerClient::handleClientChanged));
    };

    connectNotify(G_OBJECT(m_client), "notify::nm-running");
    connectNotify(G_OBJECT(m_client), "notify::wireless-enabled");
    connectNotify(G_OBJECT(m_client), "notify::wireless-hardware-enabled");
    connectNotify(G_OBJECT(m_client), "notify::connectivity");
    connectNotify(G_OBJECT(m_client), "notify::connectivity-check-available");
    connectNotify(G_OBJECT(m_client), "notify::active-connections");
    connectNotify(G_OBJECT(m_client), "notify::devices");
    connectSignal(G_OBJECT(m_client),
                  "device-added",
                  G_CALLBACK(NetworkManagerClient::handleObjectArgumentChanged));
    connectSignal(G_OBJECT(m_client),
                  "device-removed",
                  G_CALLBACK(NetworkManagerClient::handleObjectArgumentChanged));
}

void NetworkManagerClient::setSelectedDevice(NMDeviceWifi *selectedDevice)
{
    Q_UNUSED(selectedDevice)
    reconnectObjectSignals(selectedDevice);
}

void NetworkManagerClient::reconnectObjectSignals(NMDeviceWifi *selectedDevice)
{
    clearObjectSignals();
    if (!m_client)
        return;

    auto connectSignal = [this](GObject *object, const char *signal, GCallback callback) {
        if (!object)
            return;
        const gulong handler = g_signal_connect(object, signal, callback, this);
        if (handler == 0)
            return;
        g_object_ref(object);
        m_objectSignalHandlers.append({ object, handler });
    };
    auto connectNotify = [&connectSignal](GObject *object, const char *property) {
        connectSignal(object, property, G_CALLBACK(NetworkManagerClient::handleClientChanged));
    };

    const GPtrArray *devices = nm_client_get_devices(m_client);
    if (devices) {
        for (guint i = 0; i < devices->len; ++i) {
            auto *device = NM_DEVICE(g_ptr_array_index(devices, i));
            connectNotify(G_OBJECT(device), "notify::state");
            connectNotify(G_OBJECT(device), "notify::active-connection");
            connectNotify(G_OBJECT(device), "notify::managed");

            if (nm_device_get_device_type(device) != NM_DEVICE_TYPE_WIFI)
                continue;

            auto *wifi = NM_DEVICE_WIFI(device);
            connectNotify(G_OBJECT(wifi), "notify::active-access-point");
            connectNotify(G_OBJECT(wifi), "notify::last-scan");
            connectSignal(G_OBJECT(wifi),
                          "access-point-added",
                          G_CALLBACK(NetworkManagerClient::handleObjectArgumentChanged));
            connectSignal(G_OBJECT(wifi),
                          "access-point-removed",
                          G_CALLBACK(NetworkManagerClient::handleObjectArgumentChanged));
        }
    }

    if (selectedDevice) {
        const GPtrArray *accessPoints = nm_device_wifi_get_access_points(selectedDevice);
        if (accessPoints) {
            for (guint i = 0; i < accessPoints->len; ++i) {
                auto *accessPoint = NM_ACCESS_POINT(g_ptr_array_index(accessPoints, i));
                connectNotify(G_OBJECT(accessPoint), "notify::strength");
                connectNotify(G_OBJECT(accessPoint), "notify::frequency");
                connectNotify(G_OBJECT(accessPoint), "notify::flags");
                connectNotify(G_OBJECT(accessPoint), "notify::wpa-flags");
                connectNotify(G_OBJECT(accessPoint), "notify::rsn-flags");
                connectNotify(G_OBJECT(accessPoint), "notify::ssid");
                connectNotify(G_OBJECT(accessPoint), "notify::bssid");
            }
        }
    }

    const GPtrArray *connections = nm_client_get_connections(m_client);
    if (connections) {
        for (guint i = 0; i < connections->len; ++i) {
            auto *connection = NM_REMOTE_CONNECTION(g_ptr_array_index(connections, i));
            connectSignal(G_OBJECT(connection),
                          "changed",
                          G_CALLBACK(NetworkManagerClient::handleObjectChanged));
        }
    }
}

void NetworkManagerClient::clearObjectSignals()
{
    for (const auto &[object, handler] : std::as_const(m_objectSignalHandlers)) {
        g_signal_handler_disconnect(object, handler);
        g_object_unref(object);
    }
    m_objectSignalHandlers.clear();
}

void NetworkManagerClient::handleClientChanged(GObject *, GParamSpec *, gpointer userData)
{
    emit static_cast<NetworkManagerClient *>(userData)->changed();
}

void NetworkManagerClient::handleObjectChanged(GObject *, gpointer userData)
{
    emit static_cast<NetworkManagerClient *>(userData)->changed();
}

void NetworkManagerClient::handleObjectArgumentChanged(GObject *, gpointer, gpointer userData)
{
    emit static_cast<NetworkManagerClient *>(userData)->changed();
}

void NetworkManagerClient::setLastError(const QString &message)
{
    if (m_lastError == message)
        return;
    m_lastError = message;
    if (!message.isEmpty())
        qCWarning(logNetworkManagerClient).noquote() << message;
    emit lastErrorChanged();
}
