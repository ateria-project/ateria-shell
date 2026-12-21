#include "wifimanager.h"
#include "wifisecurity.h"

#include <QCoreApplication>
#include <QCryptographicHash>
#include <QPointer>
#include <QUuid>

#include <algorithm>
#include <memory>

namespace {

QString errorMessage(const GError *error, const QString &fallback)
{
    if (!error)
        return fallback;

    const auto message = [](const char *text) {
        return QCoreApplication::translate("WifiManager", text);
    };
    if (error->domain == NM_MANAGER_ERROR) {
        switch (static_cast<NMManagerError>(error->code)) {
        case NM_MANAGER_ERROR_PERMISSION_DENIED:
            return message("You do not have permission to change this Wi-Fi setting.");
        case NM_MANAGER_ERROR_UNKNOWN_CONNECTION:
            return message("The saved Wi-Fi profile no longer exists.");
        case NM_MANAGER_ERROR_UNKNOWN_DEVICE:
            return message("The Wi-Fi adapter is no longer available.");
        case NM_MANAGER_ERROR_CONNECTION_NOT_AVAILABLE:
            return message("This Wi-Fi network is not available right now.");
        case NM_MANAGER_ERROR_CONNECTION_NOT_ACTIVE:
            return message("This Wi-Fi network is not currently connected.");
        case NM_MANAGER_ERROR_CONNECTION_ALREADY_ACTIVE:
            return message("This Wi-Fi network is already connected.");
        case NM_MANAGER_ERROR_DEPENDENCY_FAILED:
            return message("A required network service is unavailable.");
        case NM_MANAGER_ERROR_MISSING_PLUGIN:
            return message("Required Wi-Fi support is not installed.");
        case NM_MANAGER_ERROR_INVALID_ARGUMENTS:
            return message("The Wi-Fi settings are invalid.");
        default:
            break;
        }
    }

    if (error->domain == NM_DEVICE_ERROR) {
        switch (static_cast<NMDeviceError>(error->code)) {
        case NM_DEVICE_ERROR_INVALID_CONNECTION:
        case NM_DEVICE_ERROR_INCOMPATIBLE_CONNECTION:
            return message("This saved Wi-Fi profile is not compatible with the adapter.");
        case NM_DEVICE_ERROR_NOT_ACTIVE:
            return message("This Wi-Fi network is not currently connected.");
        case NM_DEVICE_ERROR_NOT_ALLOWED:
            return message("The Wi-Fi adapter is not ready. Try again in a moment.");
        case NM_DEVICE_ERROR_SPECIFIC_OBJECT_NOT_FOUND:
            return message("The Wi-Fi network is no longer in range.");
        case NM_DEVICE_ERROR_MISSING_DEPENDENCIES:
            return message("A required Wi-Fi component is unavailable.");
        case NM_DEVICE_ERROR_INVALID_ARGUMENT:
            return message("The Wi-Fi settings are invalid.");
        default:
            break;
        }
    }

    if (error->domain == NM_CONNECTION_ERROR) {
        switch (static_cast<NMConnectionError>(error->code)) {
        case NM_CONNECTION_ERROR_PROPERTY_NOT_SECRET:
            return message("The saved Wi-Fi credentials are invalid.");
        case NM_CONNECTION_ERROR_SETTING_NOT_FOUND:
        case NM_CONNECTION_ERROR_PROPERTY_NOT_FOUND:
        case NM_CONNECTION_ERROR_MISSING_SETTING:
        case NM_CONNECTION_ERROR_INVALID_SETTING:
        case NM_CONNECTION_ERROR_MISSING_PROPERTY:
        case NM_CONNECTION_ERROR_INVALID_PROPERTY:
            return message("The saved Wi-Fi profile is incomplete or invalid.");
        default:
            break;
        }
    }

    if (error->domain == G_IO_ERROR) {
        switch (static_cast<GIOErrorEnum>(error->code)) {
        case G_IO_ERROR_CANCELLED:
            return message("The Wi-Fi operation was cancelled.");
        case G_IO_ERROR_TIMED_OUT:
            return message("The Wi-Fi operation timed out. Try again.");
        case G_IO_ERROR_PERMISSION_DENIED:
            return message("You do not have permission to change this Wi-Fi setting.");
        case G_IO_ERROR_BUSY:
            return message("The Wi-Fi adapter is busy. Try again in a moment.");
        case G_IO_ERROR_NETWORK_UNREACHABLE:
        case G_IO_ERROR_HOST_UNREACHABLE:
            return message("The Wi-Fi service could not be reached.");
        default:
            break;
        }
    }

    // Some NetworkManager D-Bus failures arrive through a generic GIO code.
    // Use the structured domain/code mappings above first, then recognize only
    // stable concepts. Never surface the daemon's raw message in the UI.
    const QString detail = error->message ? QString::fromUtf8(error->message).toLower() : QString();
    if (detail.contains(QStringLiteral("secrets were required"))
        || detail.contains(QStringLiteral("no secrets"))
        || detail.contains(QStringLiteral("wrong password"))
        || detail.contains(QStringLiteral("invalid password"))
        || detail.contains(QStringLiteral("authentication failed"))) {
        return message("Could not authenticate. Check the password and try again.");
    }
    if (detail.contains(QStringLiteral("not allowed while unavailable")))
        return message("The Wi-Fi adapter is still starting. Try again in a moment.");
    if (detail.contains(QStringLiteral("not authorized")) || detail.contains(QStringLiteral("permission denied")))
        return message("You do not have permission to change this Wi-Fi setting.");
    if (detail.contains(QStringLiteral("timed out")) || detail.contains(QStringLiteral("timeout")))
        return message("The Wi-Fi operation timed out. Try again.");

    return fallback;
}

QString activationFailureMessage(NMDeviceStateReason reason)
{
    const auto message = [](const char *text) {
        return QCoreApplication::translate("WifiManager", text);
    };

    switch (reason) {
    case NM_DEVICE_STATE_REASON_NO_SECRETS:
    case NM_DEVICE_STATE_REASON_SUPPLICANT_DISCONNECT:
    case NM_DEVICE_STATE_REASON_SUPPLICANT_CONFIG_FAILED:
    case NM_DEVICE_STATE_REASON_SUPPLICANT_FAILED:
    case NM_DEVICE_STATE_REASON_SUPPLICANT_TIMEOUT:
        return message("Could not authenticate. Check the password and try again.");
    case NM_DEVICE_STATE_REASON_SSID_NOT_FOUND:
        return message("The Wi-Fi network is no longer in range.");
    case NM_DEVICE_STATE_REASON_IP_CONFIG_UNAVAILABLE:
    case NM_DEVICE_STATE_REASON_IP_CONFIG_EXPIRED:
    case NM_DEVICE_STATE_REASON_DHCP_START_FAILED:
    case NM_DEVICE_STATE_REASON_DHCP_ERROR:
    case NM_DEVICE_STATE_REASON_DHCP_FAILED:
        return message("Could not obtain a network address. Try again.");
    case NM_DEVICE_STATE_REASON_IP_ADDRESS_DUPLICATE:
        return message("Another device is already using this network address.");
    case NM_DEVICE_STATE_REASON_FIRMWARE_MISSING:
        return message("Required firmware for the Wi-Fi adapter is missing.");
    case NM_DEVICE_STATE_REASON_DEPENDENCY_FAILED:
        return message("A required network service is unavailable.");
    case NM_DEVICE_STATE_REASON_CONNECTION_REMOVED:
        return message("The saved Wi-Fi profile was removed.");
    case NM_DEVICE_STATE_REASON_SLEEPING:
    case NM_DEVICE_STATE_REASON_NETWORKING_OFF:
        return message("Wi-Fi was turned off before the connection completed.");
    case NM_DEVICE_STATE_REASON_USER_REQUESTED:
        return message("The connection attempt was cancelled.");
    case NM_DEVICE_STATE_REASON_CONFIG_FAILED:
        return message("Could not configure this Wi-Fi connection.");
    default:
        return message("Could not connect to the Wi-Fi network.");
    }
}

bool deviceIsConnecting(NMDeviceState state)
{
    return state >= NM_DEVICE_STATE_PREPARE && state < NM_DEVICE_STATE_ACTIVATED;
}

QByteArray bytesFromSsid(GBytes *ssid)
{
    if (!ssid)
        return {};

    gsize size = 0;
    const auto *data = static_cast<const char *>(g_bytes_get_data(ssid, &size));
    return QByteArray(data, static_cast<qsizetype>(size));
}

QString fromCString(const char *text)
{
    return text ? QString::fromUtf8(text) : QString();
}

} // namespace

struct WifiManager::AsyncContext
{
    QPointer<WifiManager> manager;
    QString networkId;
    QString ssid;
    quint64 operationGeneration = 0;
    bool requestedAutoconnect = false;
};

WifiManager::WifiManager(QObject *parent)
    : QObject(parent)
    , m_networks(this)
    , m_savedNetworks(this)
{
    m_refreshTimer.setSingleShot(true);
    m_refreshTimer.setInterval(50);
    m_refreshTimer.setTimerType(Qt::CoarseTimer);
    connect(&m_refreshTimer, &QTimer::timeout, this, &WifiManager::refresh);

    connect(&m_operation, &WifiOperationController::busyChanged,
            this, &WifiManager::operationBusyChanged);
    connect(&m_operation, &WifiOperationController::currentOperationChanged,
            this, &WifiManager::currentOperationChanged);
    connect(&m_operation, &WifiOperationController::failed,
            this, [this](const QString &operation, const QString &message) {
                setLastError(message);
                emit operationFailed(operation, message);
                scheduleRefresh();
            });
    connect(&m_operation, &WifiOperationController::activationCheckRequested,
            this, &WifiManager::scheduleRefresh);

    m_wifiToggleTimer.setSingleShot(true);
    m_wifiToggleTimer.setInterval(2500);
    connect(&m_wifiToggleTimer, &QTimer::timeout, this, [this] {
        if (!client() || m_pendingWifiEnabled < 0)
            return;
        const bool actual = nm_client_wireless_get_enabled(client());
        if (actual != (m_pendingWifiEnabled != 0))
            setLastError(tr("NetworkManager did not change the Wi-Fi state."));
        m_pendingWifiEnabled = -1;
    });

    connect(&m_backend, &NetworkManagerClient::changed,
            this, &WifiManager::scheduleRefresh);
    connect(&m_backend, &NetworkManagerClient::readyChanged, this, [this] {
        if (m_backend.ready())
            refresh();
    });
    m_backend.initialize();
}

WifiManager::~WifiManager()
{
    m_refreshTimer.stop();
    m_wifiToggleTimer.stop();

    if (m_scanCancellable) {
        g_cancellable_cancel(m_scanCancellable);
        g_object_unref(m_scanCancellable);
        m_scanCancellable = nullptr;
    }

}

void WifiManager::handleWifiEnabledSet(GObject *source, GAsyncResult *result, gpointer userData)
{
    std::unique_ptr<AsyncContext> context(static_cast<AsyncContext *>(userData));
    if (!context->manager)
        return;

    GError *error = nullptr;
    const bool success = nm_client_dbus_set_property_finish(NM_CLIENT(source), result, &error);
    if (!success) {
        context->manager->m_wifiToggleTimer.stop();
        context->manager->m_pendingWifiEnabled = -1;
        context->manager->setLastError(errorMessage(error,
                                                    context->manager->tr("Could not change the Wi-Fi state.")));
    } else {
        context->manager->scheduleRefresh();
    }
    g_clear_error(&error);
}

void WifiManager::scheduleRefresh()
{
    if (!m_refreshTimer.isActive())
        m_refreshTimer.start();
}

QList<NMDeviceWifi *> WifiManager::wifiDeviceObjects() const
{
    QList<NMDeviceWifi *> result;
    if (!client())
        return result;

    const GPtrArray *devices = nm_client_get_devices(client());
    if (!devices)
        return result;

    for (guint i = 0; i < devices->len; ++i) {
        auto *device = NM_DEVICE(g_ptr_array_index(devices, i));
        if (nm_device_get_device_type(device) == NM_DEVICE_TYPE_WIFI)
            result.append(NM_DEVICE_WIFI(device));
    }
    return result;
}

NMClient *WifiManager::client() const
{
    return m_backend.client();
}

NMDeviceWifi *WifiManager::selectedWifiDevice() const
{
    const QList<NMDeviceWifi *> devices = wifiDeviceObjects();
    for (NMDeviceWifi *device : devices) {
        if (fromCString(nm_device_get_iface(NM_DEVICE(device))) == m_selectedDevice)
            return device;
    }
    return nullptr;
}

NMAccessPoint *WifiManager::resolveAccessPoint(const QString &path) const
{
    if (path.isEmpty())
        return nullptr;

    NMDeviceWifi *device = selectedWifiDevice();
    if (!device)
        return nullptr;

    const GPtrArray *accessPoints = nm_device_wifi_get_access_points(device);
    if (!accessPoints)
        return nullptr;

    for (guint i = 0; i < accessPoints->len; ++i) {
        auto *accessPoint = NM_ACCESS_POINT(g_ptr_array_index(accessPoints, i));
        if (fromCString(nm_object_get_path(NM_OBJECT(accessPoint))) == path)
            return accessPoint;
    }
    return nullptr;
}

NMRemoteConnection *WifiManager::resolveConnection(const QString &path) const
{
    if (path.isEmpty() || !client())
        return nullptr;

    const GPtrArray *connections = nm_client_get_connections(client());
    if (!connections)
        return nullptr;

    for (guint i = 0; i < connections->len; ++i) {
        auto *connection = NM_REMOTE_CONNECTION(g_ptr_array_index(connections, i));
        if (fromCString(nm_object_get_path(NM_OBJECT(connection))) == path)
            return connection;
    }
    return nullptr;
}

void WifiManager::refresh()
{
    if (!client())
        return;

    // A direct refresh satisfies any already queued reconciliation.
    m_refreshTimer.stop();

    const bool oldConnected = connected();
    const bool oldWifiConnected = m_wifiConnected;
    const bool oldWiredConnected = m_wiredConnected;

    const bool newAvailable = nm_client_get_nm_running(client());
    if (m_available != newAvailable) {
        m_available = newAvailable;
        emit availableChanged();
    }

    const bool newWifiEnabled = nm_client_wireless_get_enabled(client());
    if (m_pendingWifiEnabled >= 0 && newWifiEnabled == (m_pendingWifiEnabled != 0)) {
        m_wifiToggleTimer.stop();
        m_pendingWifiEnabled = -1;
        clearLastError();
    }
    if (m_wifiEnabled != newWifiEnabled) {
        m_wifiEnabled = newWifiEnabled;
        emit wifiEnabledChanged();
    }

    const bool newHardwareEnabled = nm_client_wireless_hardware_get_enabled(client());
    if (m_wifiHardwareEnabled != newHardwareEnabled) {
        m_wifiHardwareEnabled = newHardwareEnabled;
        emit wifiHardwareEnabledChanged();
    }

    const bool newCanCheck = nm_client_connectivity_check_get_available(client());
    if (m_canCheckConnectivity != newCanCheck) {
        m_canCheckConnectivity = newCanCheck;
        emit canCheckConnectivityChanged();
    }

    const int newConnectivity = nm_client_get_connectivity(client());
    if (m_connectivity != newConnectivity) {
        m_connectivity = newConnectivity;
        emit connectivityChanged();
    }

    const QList<NMDeviceWifi *> wifiDevices = wifiDeviceObjects();
    QVariantList deviceValues;
    QString automaticDevice;
    for (NMDeviceWifi *wifi : wifiDevices) {
        NMDevice *device = NM_DEVICE(wifi);
        const QString interfaceName = fromCString(nm_device_get_iface(device));
        const NMDeviceState state = nm_device_get_state(device);
        QVariantMap value;
        value.insert(QStringLiteral("interfaceName"), interfaceName);
        value.insert(QStringLiteral("description"), fromCString(nm_device_get_description(device)));
        value.insert(QStringLiteral("driver"), fromCString(nm_device_get_driver(device)));
        value.insert(QStringLiteral("hardwareAddress"), fromCString(nm_device_wifi_get_permanent_hw_address(wifi)));
        value.insert(QStringLiteral("state"), static_cast<int>(state));
        value.insert(QStringLiteral("connected"), state == NM_DEVICE_STATE_ACTIVATED);
        deviceValues.append(value);

        if (automaticDevice.isEmpty() || state == NM_DEVICE_STATE_ACTIVATED)
            automaticDevice = interfaceName;
    }
    if (m_wifiDevices != deviceValues) {
        m_wifiDevices = deviceValues;
        emit wifiDevicesChanged();
    }

    QString selected = m_preferredDevice;
    const bool preferredExists = std::any_of(wifiDevices.cbegin(), wifiDevices.cend(), [&selected](NMDeviceWifi *device) {
        return fromCString(nm_device_get_iface(NM_DEVICE(device))) == selected;
    });
    if (selected.isEmpty() || !preferredExists)
        selected = automaticDevice;
    if (m_selectedDevice != selected) {
        m_selectedDevice = selected;
        emit selectedDeviceChanged();
    }

    m_wifiConnected = false;
    m_wiredConnected = false;
    const GPtrArray *allDevices = nm_client_get_devices(client());
    if (allDevices) {
        for (guint i = 0; i < allDevices->len; ++i) {
            auto *device = NM_DEVICE(g_ptr_array_index(allDevices, i));
            if (nm_device_get_state(device) != NM_DEVICE_STATE_ACTIVATED)
                continue;
            if (nm_device_get_device_type(device) == NM_DEVICE_TYPE_WIFI)
                m_wifiConnected = true;
            if (nm_device_get_device_type(device) == NM_DEVICE_TYPE_ETHERNET)
                m_wiredConnected = true;
        }
    }

    NMDeviceWifi *selectedWifi = selectedWifiDevice();
    QString activeSsid;
    int activeStrength = 0;
    if (selectedWifi) {
        if (NMAccessPoint *accessPoint = nm_device_wifi_get_active_access_point(selectedWifi)) {
            activeSsid = displaySsid(nm_access_point_get_ssid(accessPoint));
            activeStrength = nm_access_point_get_strength(accessPoint);
        }
        refreshNetworks(selectedWifi);
        updateActivationState(selectedWifi);
    } else {
        m_networks.replace({});
    }
    refreshSavedNetworks(selectedWifi);
    m_backend.setSelectedDevice(selectedWifi);

    if (m_connectedSsid != activeSsid) {
        m_connectedSsid = activeSsid;
        emit connectedSsidChanged();
    }
    if (m_connectedStrength != activeStrength) {
        m_connectedStrength = activeStrength;
        emit connectedStrengthChanged();
    }

    emitConnectedSignals(oldWifiConnected, oldWiredConnected);
    if (oldConnected != connected())
        emit connectedChanged();
}

void WifiManager::emitConnectedSignals(bool oldWifiConnected, bool oldWiredConnected)
{
    if (oldWifiConnected != m_wifiConnected)
        emit wifiConnectedChanged();
    if (oldWiredConnected != m_wiredConnected)
        emit wiredConnectedChanged();
}

WifiManager::Security WifiManager::securityForAccessPoint(NMAccessPoint *accessPoint) const
{
    return static_cast<Security>(WifiSecurity::forAccessPoint(accessPoint));
}

WifiManager::Security WifiManager::securityForConnection(NMConnection *connection) const
{
    return static_cast<Security>(WifiSecurity::forConnection(connection));
}

QString WifiManager::displaySsid(GBytes *ssid) const
{
    if (!ssid)
        return {};

    gsize size = 0;
    const auto *data = static_cast<const guint8 *>(g_bytes_get_data(ssid, &size));
    char *utf8 = nm_utils_ssid_to_utf8(data, size);
    const QString result = fromCString(utf8);
    g_free(utf8);
    return result;
}

QString WifiManager::networkId(GBytes *ssid, Security security) const
{
    QByteArray value = bytesFromSsid(ssid);
    value.append(':');
    value.append(QByteArray::number(static_cast<int>(security)));
    return QString::fromLatin1(QCryptographicHash::hash(value, QCryptographicHash::Sha256).toHex().left(24));
}

void WifiManager::refreshNetworks(NMDeviceWifi *device)
{
    QList<WifiNetworkEntry> entries;
    QHash<QString, int> entryById;
    const GPtrArray *accessPoints = nm_device_wifi_get_access_points(device);
    NMAccessPoint *activeAccessPoint = nm_device_wifi_get_active_access_point(device);
    const NMDeviceState deviceState = nm_device_get_state(NM_DEVICE(device));

    if (accessPoints) {
        for (guint i = 0; i < accessPoints->len; ++i) {
            auto *accessPoint = NM_ACCESS_POINT(g_ptr_array_index(accessPoints, i));
            GBytes *ssid = nm_access_point_get_ssid(accessPoint);
            const QByteArray rawSsid = bytesFromSsid(ssid);
            const QString visibleSsid = displaySsid(ssid);
            if (rawSsid.isEmpty() || visibleSsid.isEmpty())
                continue;

            const Security security = securityForAccessPoint(accessPoint);
            const QString id = networkId(ssid, security);
            const int strength = nm_access_point_get_strength(accessPoint);
            auto existing = entryById.constFind(id);
            if (existing != entryById.cend()) {
                WifiNetworkEntry &entry = entries[*existing];
                if (strength > entry.strength) {
                    entry.strength = strength;
                    entry.frequency = static_cast<int>(nm_access_point_get_frequency(accessPoint));
                    entry.bssid = fromCString(nm_access_point_get_bssid(accessPoint));
                    entry.accessPoint = accessPoint;
                    entry.accessPointPath = fromCString(nm_object_get_path(NM_OBJECT(accessPoint)));
                }
                continue;
            }

            WifiNetworkEntry entry;
            entry.id = id;
            entry.ssid = visibleSsid;
            entry.ssidBytes = rawSsid;
            entry.strength = strength;
            entry.security = security;
            entry.securityName = securityLabel(security);
            entry.frequency = static_cast<int>(nm_access_point_get_frequency(accessPoint));
            entry.bssid = fromCString(nm_access_point_get_bssid(accessPoint));
            entry.deviceName = fromCString(nm_device_get_iface(NM_DEVICE(device)));
            entry.accessPoint = accessPoint;
            entry.accessPointPath = fromCString(nm_object_get_path(NM_OBJECT(accessPoint)));
            entry.hidden = false;
            entryById.insert(id, entries.size());
            entries.append(entry);
        }
    }

    const GPtrArray *connections = nm_client_get_connections(client());
    const QString activeUuid = [&] {
        NMActiveConnection *active = nm_device_get_active_connection(NM_DEVICE(device));
        return active ? fromCString(nm_active_connection_get_uuid(active)) : QString();
    }();

    const QString activeId = activeAccessPoint
        ? networkId(nm_access_point_get_ssid(activeAccessPoint),
                    securityForAccessPoint(activeAccessPoint))
        : QString();

    for (WifiNetworkEntry &entry : entries) {
        NMRemoteConnection *selectedConnection = nullptr;
        if (entry.accessPoint && connections) {
            for (guint i = 0; i < connections->len; ++i) {
                auto *candidate = NM_REMOTE_CONNECTION(g_ptr_array_index(connections, i));
                if (!nm_access_point_connection_valid(entry.accessPoint, NM_CONNECTION(candidate)))
                    continue;
                const QString uuid = fromCString(nm_connection_get_uuid(NM_CONNECTION(candidate)));
                if (!selectedConnection || uuid == activeUuid)
                    selectedConnection = candidate;
                if (uuid == activeUuid)
                    break;
            }
        }

        entry.connection = selectedConnection;
        entry.connectionPath = selectedConnection
            ? fromCString(nm_object_get_path(NM_OBJECT(selectedConnection)))
            : QString();
        entry.known = selectedConnection != nullptr;
        if (selectedConnection) {
            entry.profileUuid = fromCString(nm_connection_get_uuid(NM_CONNECTION(selectedConnection)));
            if (auto *setting = nm_connection_get_setting_connection(NM_CONNECTION(selectedConnection)))
                entry.autoconnect = nm_setting_connection_get_autoconnect(setting);
        }

        if (activeAccessPoint) {
            entry.connected = deviceState == NM_DEVICE_STATE_ACTIVATED && entry.id == activeId;
            entry.connecting = deviceIsConnecting(deviceState) && entry.id == activeId;
        }
        if (m_operation.busy() && m_operation.currentOperation() == QStringLiteral("connect")
            && entry.id == m_operation.pendingNetworkId()) {
            entry.connecting = true;
        }
    }

    std::sort(entries.begin(), entries.end(), [](const WifiNetworkEntry &left, const WifiNetworkEntry &right) {
        if (left.connected != right.connected)
            return left.connected;
        if (left.connecting != right.connecting)
            return left.connecting;
        if (left.known != right.known)
            return left.known;
        if (left.strength != right.strength)
            return left.strength > right.strength;
        return QString::localeAwareCompare(left.ssid, right.ssid) < 0;
    });

    m_networks.replace(std::move(entries));
}

void WifiManager::refreshSavedNetworks(NMDeviceWifi *device)
{
    QList<WifiNetworkEntry> entries;
    if (!client()) {
        m_savedNetworks.replace({});
        return;
    }

    QHash<QString, NMDeviceState> activeProfiles;
    for (NMDeviceWifi *wifiDevice : wifiDeviceObjects()) {
        NMActiveConnection *active = nm_device_get_active_connection(NM_DEVICE(wifiDevice));
        if (!active)
            continue;
        activeProfiles.insert(fromCString(nm_active_connection_get_uuid(active)),
                              nm_device_get_state(NM_DEVICE(wifiDevice)));
    }

    const GPtrArray *connections = nm_client_get_connections(client());
    if (!connections) {
        m_savedNetworks.replace({});
        return;
    }

    const GPtrArray *accessPoints = device ? nm_device_wifi_get_access_points(device) : nullptr;
    for (guint connectionIndex = 0; connectionIndex < connections->len; ++connectionIndex) {
        auto *connection = NM_REMOTE_CONNECTION(g_ptr_array_index(connections, connectionIndex));
        NMConnection *baseConnection = NM_CONNECTION(connection);
        auto *wireless = nm_connection_get_setting_wireless(baseConnection);
        auto *connectionSetting = nm_connection_get_setting_connection(baseConnection);
        if (!wireless || !connectionSetting)
            continue;
        const char *mode = nm_setting_wireless_get_mode(wireless);
        if (mode && g_strcmp0(mode, NM_SETTING_WIRELESS_MODE_INFRA) != 0)
            continue;

        GBytes *ssid = nm_setting_wireless_get_ssid(wireless);
        const QByteArray rawSsid = bytesFromSsid(ssid);
        const QString visibleSsid = displaySsid(ssid);
        const QString uuid = fromCString(nm_setting_connection_get_uuid(connectionSetting));
        if (rawSsid.isEmpty() || visibleSsid.isEmpty() || uuid.isEmpty())
            continue;

        WifiNetworkEntry entry;
        entry.id = QStringLiteral("profile:") + uuid;
        entry.ssid = visibleSsid;
        entry.ssidBytes = rawSsid;
        entry.security = securityForConnection(baseConnection);
        entry.securityName = securityLabel(entry.security);
        entry.known = true;
        entry.autoconnect = nm_setting_connection_get_autoconnect(connectionSetting);
        entry.hidden = nm_setting_wireless_get_hidden(wireless);
        entry.deviceName = device ? fromCString(nm_device_get_iface(NM_DEVICE(device))) : QString();
        entry.profileUuid = uuid;
        entry.connection = connection;
        entry.connectionPath = fromCString(nm_object_get_path(NM_OBJECT(connection)));

        const auto active = activeProfiles.constFind(uuid);
        if (active != activeProfiles.cend()) {
            entry.connected = *active == NM_DEVICE_STATE_ACTIVATED;
            entry.connecting = deviceIsConnecting(*active);
        }
        if (m_operation.busy() && m_operation.currentOperation() == QStringLiteral("connect")
            && entry.id == m_operation.pendingNetworkId()) {
            entry.connecting = true;
        }

        if (accessPoints) {
            for (guint accessPointIndex = 0; accessPointIndex < accessPoints->len; ++accessPointIndex) {
                auto *accessPoint = NM_ACCESS_POINT(g_ptr_array_index(accessPoints, accessPointIndex));
                if (!nm_access_point_connection_valid(accessPoint, baseConnection)
                    || nm_access_point_get_strength(accessPoint) <= entry.strength) {
                    continue;
                }

                entry.strength = nm_access_point_get_strength(accessPoint);
                entry.frequency = static_cast<int>(nm_access_point_get_frequency(accessPoint));
                entry.bssid = fromCString(nm_access_point_get_bssid(accessPoint));
                entry.accessPoint = accessPoint;
                entry.accessPointPath = fromCString(nm_object_get_path(NM_OBJECT(accessPoint)));
            }
        }

        entries.append(entry);
    }

    std::sort(entries.begin(), entries.end(), [](const WifiNetworkEntry &left, const WifiNetworkEntry &right) {
        if (left.connected != right.connected)
            return left.connected;
        if (left.connecting != right.connecting)
            return left.connecting;
        return QString::localeAwareCompare(left.ssid, right.ssid) < 0;
    });
    m_savedNetworks.replace(std::move(entries));
}

const WifiNetworkEntry *WifiManager::network(const QString &networkIdValue) const
{
    if (const WifiNetworkEntry *entry = m_networks.find(networkIdValue))
        return entry;
    return m_savedNetworks.find(networkIdValue);
}

bool WifiManager::setWifiEnabled(bool enabled)
{
    if (!client() || !m_available) {
        setLastError(tr("The Wi-Fi service is unavailable."));
        return false;
    }
    if (enabled && !m_wifiHardwareEnabled) {
        setLastError(tr("Wi-Fi is disabled by a hardware switch."));
        return false;
    }

    if (m_wifiEnabled == enabled)
        return true;

    clearLastError();
    m_pendingWifiEnabled = enabled ? 1 : 0;
    m_wifiToggleTimer.start();

    GVariant *value = g_variant_ref_sink(g_variant_new_boolean(enabled));
    auto *context = new AsyncContext { QPointer<WifiManager>(this), {}, {}, 0 };
    nm_client_dbus_set_property(client(),
                                "/org/freedesktop/NetworkManager",
                                "org.freedesktop.NetworkManager",
                                "WirelessEnabled",
                                value,
                                5000,
                                nullptr,
                                WifiManager::handleWifiEnabledSet,
                                context);
    g_variant_unref(value);
    return true;
}

bool WifiManager::selectDevice(const QString &interfaceName)
{
    const QList<NMDeviceWifi *> devices = wifiDeviceObjects();
    const bool exists = std::any_of(devices.cbegin(), devices.cend(), [&interfaceName](NMDeviceWifi *device) {
        return fromCString(nm_device_get_iface(NM_DEVICE(device))) == interfaceName;
    });
    if (!exists) {
        setLastError(tr("Wi-Fi adapter %1 is unavailable.").arg(interfaceName));
        return false;
    }

    m_preferredDevice = interfaceName;
    clearLastError();
    refresh();
    return true;
}

bool WifiManager::requestScan()
{
    NMDeviceWifi *device = selectedWifiDevice();
    if (!device) {
        setLastError(tr("No Wi-Fi adapter is available."));
        return false;
    }
    if (!m_wifiEnabled) {
        setLastError(tr("Wi-Fi is turned off."));
        return false;
    }
    if (m_scanInFlight)
        return false;

    // NetworkManager reports wireless-enabled before the device finishes
    // moving out of UNAVAILABLE. Queueing a scan during that transition
    // produces a noisy "Scanning not allowed while unavailable" failure.
    // Let the QML retry loop call us again once the device is scan-ready.
    if (nm_device_get_state(NM_DEVICE(device)) < NM_DEVICE_STATE_DISCONNECTED) {
        clearLastError();
        return false;
    }

    clearLastError();
    m_scanCancellable = g_cancellable_new();
    m_scanInFlight = true;
    emit scanningChanged();
    auto *context = new AsyncContext { QPointer<WifiManager>(this), {}, {}, 0 };
    nm_device_wifi_request_scan_async(device,
                                      m_scanCancellable,
                                      WifiManager::handleScanFinished,
                                      context);
    return true;
}

void WifiManager::handleScanFinished(GObject *source, GAsyncResult *result, gpointer userData)
{
    std::unique_ptr<AsyncContext> context(static_cast<AsyncContext *>(userData));
    GError *error = nullptr;
    const bool success = nm_device_wifi_request_scan_finish(NM_DEVICE_WIFI(source), result, &error);
    if (!context->manager) {
        g_clear_error(&error);
        return;
    }

    WifiManager *manager = context->manager;
    if (manager->m_scanCancellable) {
        g_object_unref(manager->m_scanCancellable);
        manager->m_scanCancellable = nullptr;
    }
    manager->m_scanInFlight = false;
    emit manager->scanningChanged();
    const QString message = success ? QString() : errorMessage(error, manager->tr("Could not scan for Wi-Fi networks."));
    if (!success && !g_error_matches(error, G_IO_ERROR, G_IO_ERROR_CANCELLED))
        manager->setLastError(message);
    emit manager->scanFinished(success, message);
    manager->scheduleRefresh();
    g_clear_error(&error);
}

bool WifiManager::checkConnectivity()
{
    if (!client() || !m_canCheckConnectivity)
        return false;

    auto *context = new AsyncContext { QPointer<WifiManager>(this), {}, {}, 0 };
    nm_client_check_connectivity_async(client(), nullptr, WifiManager::handleConnectivityFinished, context);
    return true;
}

void WifiManager::handleConnectivityFinished(GObject *source, GAsyncResult *result, gpointer userData)
{
    std::unique_ptr<AsyncContext> context(static_cast<AsyncContext *>(userData));
    GError *error = nullptr;
    nm_client_check_connectivity_finish(NM_CLIENT(source), result, &error);
    if (context->manager) {
        if (error)
            context->manager->setLastError(errorMessage(error, context->manager->tr("Could not check internet connectivity.")));
        context->manager->scheduleRefresh();
    }
    g_clear_error(&error);
}

QString WifiManager::validatePassword(int securityValue, const QString &password) const
{
    return WifiSecurity::validate(static_cast<WifiSecurity::Type>(securityValue), password);
}

QString WifiManager::securityLabel(int securityValue) const
{
    return WifiSecurity::label(static_cast<WifiSecurity::Type>(securityValue));
}

NMConnection *WifiManager::createConnection(const QString &ssid,
                                             const QByteArray &ssidBytes,
                                             const QString &password,
                                             Security security,
                                             bool hidden) const
{
    return WifiSecurity::createConnection(ssid, ssidBytes, password,
                                          static_cast<WifiSecurity::Type>(security), hidden);
}

bool WifiManager::connectNetwork(const QString &networkIdValue)
{
    const WifiNetworkEntry *entry = network(networkIdValue);
    if (!entry) {
        setLastError(tr("The Wi-Fi network is no longer available."));
        return false;
    }
    if (entry->connected)
        return true;
    if (!entry->known && entry->security != Open && entry->security != Owe) {
        emit credentialsRequired(entry->id, entry->ssid, entry->security);
        return true;
    }
    return activateEntry(*entry, {});
}

bool WifiManager::connectNetworkWithPassword(const QString &networkIdValue, const QString &password)
{
    const WifiNetworkEntry *entry = network(networkIdValue);
    if (!entry) {
        setLastError(tr("The Wi-Fi network is no longer available."));
        return false;
    }
    const QString validationError = validatePassword(entry->security, password);
    if (!validationError.isEmpty()) {
        setLastError(validationError);
        return false;
    }
    return activateEntry(*entry, password);
}

bool WifiManager::activateEntry(const WifiNetworkEntry &entry, const QString &password)
{
    NMDeviceWifi *device = selectedWifiDevice();
    if (!device) {
        setLastError(tr("No Wi-Fi adapter is available."));
        return false;
    }

    NMAccessPoint *accessPoint = entry.accessPointPath.isEmpty()
        ? entry.accessPoint
        : resolveAccessPoint(entry.accessPointPath);
    if (!entry.accessPointPath.isEmpty() && !accessPoint) {
        setLastError(tr("The Wi-Fi network is no longer available."));
        return false;
    }

    NMRemoteConnection *connection = entry.connectionPath.isEmpty()
        ? entry.connection
        : resolveConnection(entry.connectionPath);
    if (!entry.connectionPath.isEmpty() && !connection) {
        setLastError(tr("The saved Wi-Fi network is no longer available."));
        return false;
    }

    if (connection && password.isEmpty()) {
        if (!beginOperation(QStringLiteral("connect"), entry.id, entry.ssid))
            return false;
        auto *context = new AsyncContext {
            QPointer<WifiManager>(this), entry.id, entry.ssid, m_operation.generation()
        };
        const char *specific = accessPoint ? nm_object_get_path(NM_OBJECT(accessPoint)) : nullptr;
        nm_client_activate_connection_async(client(),
                                            NM_CONNECTION(connection),
                                            NM_DEVICE(device),
                                            specific,
                                            m_operation.cancellable(),
                                            WifiManager::handleActivationFinished,
                                            context);
        return true;
    }
    return activateNew(entry.id,
                       entry.ssid,
                       entry.ssidBytes,
                       password,
                       static_cast<Security>(entry.security),
                       false,
                       accessPoint);
}

bool WifiManager::activateNew(const QString &id,
                              const QString &ssid,
                              const QByteArray &ssidBytes,
                              const QString &password,
                              Security security,
                              bool hidden,
                              NMAccessPoint *accessPoint)
{
    NMDeviceWifi *device = selectedWifiDevice();
    if (!device) {
        setLastError(tr("No Wi-Fi adapter is available."));
        return false;
    }
    if (security == Enterprise || security == UnknownSecurity) {
        setLastError(tr("Enterprise Wi-Fi networks must be configured in system network settings."));
        return false;
    }
    const QString validationError = validatePassword(security, password);
    if (!validationError.isEmpty()) {
        setLastError(validationError);
        return false;
    }

    NMConnection *connection = createConnection(ssid, ssidBytes, password, security, hidden);
    if (!connection) {
        setLastError(tr("Could not create the Wi-Fi settings."));
        return false;
    }
    if (!beginOperation(QStringLiteral("connect"), id, ssid)) {
        g_object_unref(connection);
        return false;
    }

    auto *context = new AsyncContext { QPointer<WifiManager>(this), id, ssid, m_operation.generation() };
    const char *specific = accessPoint ? nm_object_get_path(NM_OBJECT(accessPoint)) : nullptr;
    nm_client_add_and_activate_connection_async(client(),
                                                connection,
                                                NM_DEVICE(device),
                                                specific,
                                                m_operation.cancellable(),
                                                WifiManager::handleAddActivationFinished,
                                                context);
    g_object_unref(connection);
    return true;
}

bool WifiManager::addAndConnect(const QString &ssid,
                                const QString &password,
                                int securityValue,
                                bool hidden)
{
    if (ssid.trimmed().isEmpty()) {
        setLastError(tr("The network name cannot be empty."));
        return false;
    }
    if (ssid.contains(u'\n') || ssid.contains(u'\r')) {
        setLastError(tr("The network name cannot contain a newline."));
        return false;
    }
    const QByteArray bytes = ssid.toUtf8();
    if (bytes.size() > 32) {
        setLastError(tr("A Wi-Fi network name cannot exceed 32 bytes."));
        return false;
    }

    if (securityValue < Open || securityValue >= UnknownSecurity) {
        setLastError(tr("The selected Wi-Fi security type is not supported."));
        return false;
    }

    const Security security = static_cast<Security>(securityValue);
    GBytes *ssidBytes = g_bytes_new(bytes.constData(), static_cast<gsize>(bytes.size()));
    const QString id = networkId(ssidBytes, security);
    g_bytes_unref(ssidBytes);
    return activateNew(id, ssid, bytes, password, security, hidden, nullptr);
}

void WifiManager::handleActivationFinished(GObject *source, GAsyncResult *result, gpointer userData)
{
    std::unique_ptr<AsyncContext> context(static_cast<AsyncContext *>(userData));
    GError *error = nullptr;
    NMActiveConnection *active = nm_client_activate_connection_finish(NM_CLIENT(source), result, &error);
    if (active)
        g_object_unref(active);
    if (context->manager
        && context->manager->m_operation.isCurrent(context->operationGeneration)) {
        if (error)
            context->manager->failOperation(errorMessage(error, context->manager->tr("Could not connect to the Wi-Fi network.")));
        else
            context->manager->markActivationAccepted();
    }
    g_clear_error(&error);
}

void WifiManager::handleAddActivationFinished(GObject *source, GAsyncResult *result, gpointer userData)
{
    std::unique_ptr<AsyncContext> context(static_cast<AsyncContext *>(userData));
    GError *error = nullptr;
    NMActiveConnection *active = nm_client_add_and_activate_connection_finish(NM_CLIENT(source), result, &error);
    if (active)
        g_object_unref(active);
    if (context->manager
        && context->manager->m_operation.isCurrent(context->operationGeneration)) {
        if (error)
            context->manager->failOperation(errorMessage(error, context->manager->tr("Could not save and connect to the Wi-Fi network.")));
        else
            context->manager->markActivationAccepted();
    }
    g_clear_error(&error);
}

bool WifiManager::disconnectNetwork(const QString &networkIdValue)
{
    const WifiNetworkEntry *entry = network(networkIdValue);
    NMDeviceWifi *device = selectedWifiDevice();
    if (!entry || !device || !entry->connected) {
        setLastError(tr("The selected Wi-Fi network is not connected."));
        return false;
    }
    if (!beginOperation(QStringLiteral("disconnect"), entry->id, entry->ssid))
        return false;

    auto *context = new AsyncContext {
        QPointer<WifiManager>(this), entry->id, entry->ssid, m_operation.generation()
    };
    nm_device_disconnect_async(NM_DEVICE(device),
                               m_operation.cancellable(),
                               WifiManager::handleDisconnectFinished,
                               context);
    return true;
}

void WifiManager::handleDisconnectFinished(GObject *source, GAsyncResult *result, gpointer userData)
{
    std::unique_ptr<AsyncContext> context(static_cast<AsyncContext *>(userData));
    GError *error = nullptr;
    const bool success = nm_device_disconnect_finish(NM_DEVICE(source), result, &error);
    if (context->manager
        && context->manager->m_operation.isCurrent(context->operationGeneration)) {
        WifiManager *manager = context->manager;
        if (!success)
            manager->failOperation(errorMessage(error, manager->tr("Could not disconnect from the Wi-Fi network.")));
        else {
            const QString id = manager->m_operation.pendingNetworkId();
            manager->finishOperation();
            emit manager->networkDisconnected(id);
            manager->scheduleRefresh();
        }
    }
    g_clear_error(&error);
}

bool WifiManager::forgetNetwork(const QString &networkIdValue)
{
    const WifiNetworkEntry *entry = network(networkIdValue);
    NMRemoteConnection *connection = entry && !entry->connectionPath.isEmpty()
        ? resolveConnection(entry->connectionPath)
        : (entry ? entry->connection : nullptr);
    if (!entry || !connection) {
        setLastError(tr("This Wi-Fi network is not saved."));
        return false;
    }
    if (!beginOperation(QStringLiteral("forget"), entry->id, entry->ssid))
        return false;

    auto *context = new AsyncContext {
        QPointer<WifiManager>(this), entry->id, entry->ssid, m_operation.generation()
    };
    nm_remote_connection_delete_async(connection,
                                      m_operation.cancellable(),
                                      WifiManager::handleDeleteFinished,
                                      context);
    return true;
}

void WifiManager::handleDeleteFinished(GObject *source, GAsyncResult *result, gpointer userData)
{
    std::unique_ptr<AsyncContext> context(static_cast<AsyncContext *>(userData));
    GError *error = nullptr;
    const bool success = nm_remote_connection_delete_finish(NM_REMOTE_CONNECTION(source), result, &error);
    if (context->manager
        && context->manager->m_operation.isCurrent(context->operationGeneration)) {
        WifiManager *manager = context->manager;
        if (!success)
            manager->failOperation(errorMessage(error, manager->tr("Could not forget the Wi-Fi network.")));
        else {
            const QString id = manager->m_operation.pendingNetworkId();
            manager->finishOperation();
            emit manager->networkForgotten(id);
            manager->scheduleRefresh();
        }
    }
    g_clear_error(&error);
}

bool WifiManager::setAutoconnect(const QString &networkIdValue, bool enabled)
{
    const WifiNetworkEntry *entry = network(networkIdValue);
    NMRemoteConnection *connection = entry && !entry->connectionPath.isEmpty()
        ? resolveConnection(entry->connectionPath)
        : (entry ? entry->connection : nullptr);
    if (!entry || !connection) {
        setLastError(tr("This Wi-Fi network is not saved."));
        return false;
    }
    auto *setting = nm_connection_get_setting_connection(NM_CONNECTION(connection));
    if (!setting) {
        setLastError(tr("The saved Wi-Fi settings are invalid."));
        return false;
    }
    if (!beginOperation(QStringLiteral("autoconnect"), entry->id, entry->ssid))
        return false;

    NMConnection *updated = nm_simple_connection_new_clone(NM_CONNECTION(connection));
    auto *updatedSetting = nm_connection_get_setting_connection(updated);
    if (!updatedSetting) {
        g_object_unref(updated);
        failOperation(tr("The saved Wi-Fi settings are invalid."));
        return false;
    }
    g_object_set(G_OBJECT(updatedSetting), NM_SETTING_CONNECTION_AUTOCONNECT, enabled, nullptr);

    GVariant *settings = nm_connection_to_dbus(updated, NM_CONNECTION_SERIALIZE_ALL);
    g_object_unref(updated);

    auto *context = new AsyncContext {
        QPointer<WifiManager>(this), entry->id, entry->ssid, m_operation.generation()
    };
    context->requestedAutoconnect = enabled;
    nm_remote_connection_update2(connection,
                                 settings,
                                 NM_SETTINGS_UPDATE2_FLAG_TO_DISK,
                                 nullptr,
                                 m_operation.cancellable(),
                                 WifiManager::handleUpdateFinished,
                                 context);
    g_variant_unref(settings);
    return true;
}

void WifiManager::handleUpdateFinished(GObject *source, GAsyncResult *result, gpointer userData)
{
    std::unique_ptr<AsyncContext> context(static_cast<AsyncContext *>(userData));
    GError *error = nullptr;
    GVariant *settings = nm_remote_connection_update2_finish(NM_REMOTE_CONNECTION(source),
                                                             result,
                                                             &error);
    if (settings)
        g_variant_unref(settings);

    if (context->manager
        && context->manager->m_operation.isCurrent(context->operationGeneration)) {
        if (error)
            context->manager->failOperation(errorMessage(error, context->manager->tr("Could not update the saved Wi-Fi network.")));
        else {
            WifiManager *manager = context->manager;
            const QString id = context->networkId;
            const bool enabled = context->requestedAutoconnect;
            manager->finishOperation();
            emit manager->networkAutoconnectChanged(id, enabled);
            manager->scheduleRefresh();
        }
    }
    g_clear_error(&error);
}

bool WifiManager::beginOperation(const QString &operation, const QString &networkIdValue, const QString &ssid)
{
    if (!m_operation.begin(operation, networkIdValue, ssid)) {
        setLastError(tr("Another Wi-Fi operation is already in progress."));
        return false;
    }

    clearLastError();
    scheduleRefresh();
    return true;
}

void WifiManager::markActivationAccepted()
{
    m_operation.markActivationAccepted();
    scheduleRefresh();
}

void WifiManager::updateActivationState(NMDeviceWifi *device)
{
    if (!m_operation.busy() || m_operation.currentOperation() != QStringLiteral("connect") || !m_operation.activationAccepted())
        return;

    const NMDeviceState state = nm_device_get_state(NM_DEVICE(device));
    NMAccessPoint *activeAccessPoint = nm_device_wifi_get_active_access_point(device);
    const QString activeNetworkId = activeAccessPoint
        ? networkId(nm_access_point_get_ssid(activeAccessPoint), securityForAccessPoint(activeAccessPoint))
        : QString();
    NMActiveConnection *activeConnection = nm_device_get_active_connection(NM_DEVICE(device));
    const QString activeProfileId = activeConnection
        ? QStringLiteral("profile:") + fromCString(nm_active_connection_get_uuid(activeConnection))
        : QString();
    const bool requestedNetworkIsActive = activeNetworkId == m_operation.pendingNetworkId()
        || activeProfileId == m_operation.pendingNetworkId();
    if (state == NM_DEVICE_STATE_ACTIVATED && requestedNetworkIsActive) {
        const QString id = m_operation.pendingNetworkId();
        const QString ssid = m_operation.pendingSsid();
        finishOperation();
        emit networkConnected(id, ssid);
        checkConnectivity();
        return;
    }
    if (state == NM_DEVICE_STATE_FAILED
        || (m_operation.activationElapsed().hasExpired(3000) && state <= NM_DEVICE_STATE_DISCONNECTED)) {
        const NMDeviceStateReason reason = nm_device_get_state_reason(NM_DEVICE(device));
        failOperation(activationFailureMessage(reason));
    }
}

void WifiManager::finishOperation()
{
    m_operation.finish();
}

void WifiManager::failOperation(const QString &message)
{
    m_operation.fail(message);
}

void WifiManager::cancelOperation()
{
    m_operation.cancel();
}

void WifiManager::setLastError(const QString &message)
{
    if (m_lastError == message)
        return;
    m_lastError = message;
    emit lastErrorChanged();
}

void WifiManager::clearLastError()
{
    setLastError({});
}
