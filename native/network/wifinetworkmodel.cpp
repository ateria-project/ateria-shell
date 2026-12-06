#include "wifinetworkmodel.h"

#include <QHash>
#include <QVariant>

#include <algorithm>

bool WifiNetworkEntry::operator==(const WifiNetworkEntry &other) const
{
    return id == other.id && ssid == other.ssid && ssidBytes == other.ssidBytes
        && strength == other.strength && security == other.security
        && securityName == other.securityName && known == other.known
        && connected == other.connected && connecting == other.connecting
        && autoconnect == other.autoconnect && hidden == other.hidden
        && frequency == other.frequency && bssid == other.bssid
        && deviceName == other.deviceName && profileUuid == other.profileUuid
        && accessPointPath == other.accessPointPath
        && connectionPath == other.connectionPath;
}

WifiNetworkModel::WifiNetworkModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

int WifiNetworkModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : m_entries.size();
}

QVariant WifiNetworkModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_entries.size())
        return {};

    const WifiNetworkEntry &entry = m_entries.at(index.row());
    switch (role) {
    case NetworkIdRole:
        return entry.id;
    case SsidRole:
        return entry.ssid;
    case StrengthRole:
        return entry.strength;
    case SecurityRole:
        return entry.security;
    case SecurityNameRole:
        return entry.securityName;
    case KnownRole:
        return entry.known;
    case ConnectedRole:
        return entry.connected;
    case ConnectingRole:
        return entry.connecting;
    case AutoconnectRole:
        return entry.autoconnect;
    case HiddenRole:
        return entry.hidden;
    case FrequencyRole:
        return entry.frequency;
    case BssidRole:
        return entry.bssid;
    case DeviceNameRole:
        return entry.deviceName;
    case ProfileUuidRole:
        return entry.profileUuid;
    case CanForgetRole:
        return entry.connection != nullptr;
    default:
        return {};
    }
}

QHash<int, QByteArray> WifiNetworkModel::roleNames() const
{
    return {
        { NetworkIdRole, "networkId" },
        { SsidRole, "ssid" },
        { StrengthRole, "strength" },
        { SecurityRole, "security" },
        { SecurityNameRole, "securityName" },
        { KnownRole, "known" },
        { ConnectedRole, "connected" },
        { ConnectingRole, "connecting" },
        { AutoconnectRole, "autoconnect" },
        { HiddenRole, "hidden" },
        { FrequencyRole, "frequency" },
        { BssidRole, "bssid" },
        { DeviceNameRole, "deviceName" },
        { ProfileUuidRole, "profileUuid" },
        { CanForgetRole, "canForget" },
    };
}

const WifiNetworkEntry *WifiNetworkModel::find(const QString &networkId) const
{
    for (const WifiNetworkEntry &entry : m_entries) {
        if (entry.id == networkId)
            return &entry;
    }
    return nullptr;
}

void WifiNetworkModel::replace(QList<WifiNetworkEntry> entries)
{
    if (m_entries == entries)
        return;

    const int oldCount = m_entries.size();

    QHash<QString, int> incomingRows;
    incomingRows.reserve(entries.size());
    for (int row = 0; row < entries.size(); ++row)
        incomingRows.insert(entries.at(row).id, row);

    // Remove rows that disappeared. Iterating backwards keeps the remaining
    // row indexes valid until the next step.
    for (int row = m_entries.size() - 1; row >= 0; --row) {
        if (incomingRows.contains(m_entries.at(row).id))
            continue;

        beginRemoveRows({}, row, row);
        m_entries.removeAt(row);
        endRemoveRows();
    }

    // Reconcile by stable ID instead of resetting the model. A model reset
    // destroys every QML delegate, including an open per-network popup.
    QHash<QString, int> currentRows;
    currentRows.reserve(m_entries.size());
    for (int row = 0; row < m_entries.size(); ++row)
        currentRows.insert(m_entries.at(row).id, row);

    for (int targetRow = 0; targetRow < entries.size(); ++targetRow) {
        const WifiNetworkEntry &newEntry = entries.at(targetRow);
        const int currentRow = currentRows.value(newEntry.id, -1);

        if (currentRow < 0) {
            beginInsertRows({}, targetRow, targetRow);
            m_entries.insert(targetRow, newEntry);
            endInsertRows();

            for (int row = targetRow; row < m_entries.size(); ++row)
                currentRows.insert(m_entries.at(row).id, row);
            continue;
        }

        if (currentRow != targetRow) {
            beginMoveRows({}, currentRow, currentRow, {}, targetRow);
            m_entries.move(currentRow, targetRow);
            endMoveRows();

            const int first = std::min(currentRow, targetRow);
            const int last = std::max(currentRow, targetRow);
            for (int row = first; row <= last; ++row)
                currentRows.insert(m_entries.at(row).id, row);
        }

        if (!(m_entries.at(targetRow) == newEntry)) {
            m_entries[targetRow] = newEntry;
            emit dataChanged(index(targetRow), index(targetRow), {
                NetworkIdRole, SsidRole, StrengthRole, SecurityRole, SecurityNameRole,
                KnownRole, ConnectedRole, ConnectingRole, AutoconnectRole, HiddenRole,
                FrequencyRole, BssidRole, DeviceNameRole, ProfileUuidRole, CanForgetRole
            });
        }
    }

    if (oldCount != m_entries.size())
        emit countChanged();
}
