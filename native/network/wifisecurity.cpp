#include "wifisecurity.h"

#include <QCoreApplication>
#include <QUuid>

#include <algorithm>

namespace WifiSecurity {

namespace {

QString translate(const char *text)
{
    return QCoreApplication::translate("WifiManager", text);
}

} // namespace

Type forAccessPoint(NMAccessPoint *accessPoint)
{
    if (!accessPoint)
        return Type::Unknown;

    const NM80211ApFlags flags = nm_access_point_get_flags(accessPoint);
    const NM80211ApSecurityFlags wpa = nm_access_point_get_wpa_flags(accessPoint);
    const NM80211ApSecurityFlags rsn = nm_access_point_get_rsn_flags(accessPoint);
    const guint32 security = static_cast<guint32>(wpa) | static_cast<guint32>(rsn);

    if (security & NM_802_11_AP_SEC_KEY_MGMT_SAE)
        return Type::Wpa3Personal;
    if (security & (NM_802_11_AP_SEC_KEY_MGMT_OWE | NM_802_11_AP_SEC_KEY_MGMT_OWE_TM))
        return Type::Owe;
    if (security & NM_802_11_AP_SEC_KEY_MGMT_802_1X)
        return Type::Enterprise;
    if (security & NM_802_11_AP_SEC_KEY_MGMT_PSK)
        return Type::WpaPersonal;
    if (flags & NM_802_11_AP_FLAGS_PRIVACY)
        return Type::Wep;
    return Type::Open;
}

Type forConnection(NMConnection *connection)
{
    if (!connection)
        return Type::Unknown;

    auto *security = nm_connection_get_setting_wireless_security(connection);
    if (!security)
        return Type::Open;

    const QString keyManagement = QString::fromUtf8(
        nm_setting_wireless_security_get_key_mgmt(security));
    if (keyManagement == QStringLiteral("sae"))
        return Type::Wpa3Personal;
    if (keyManagement == QStringLiteral("owe"))
        return Type::Owe;
    if (keyManagement == QStringLiteral("wpa-eap")
        || keyManagement == QStringLiteral("ieee8021x"))
        return Type::Enterprise;
    if (keyManagement == QStringLiteral("wpa-psk"))
        return Type::WpaPersonal;
    if (nm_setting_wireless_security_get_wep_key(security, 0))
        return Type::Wep;
    return Type::Unknown;
}

QString label(Type type)
{
    switch (type) {
    case Type::Open:
        return translate("Open");
    case Type::Wep:
        return translate("WEP");
    case Type::WpaPersonal:
        return translate("WPA/WPA2 Personal");
    case Type::Wpa3Personal:
        return translate("WPA3 Personal");
    case Type::Owe:
        return translate("Enhanced Open");
    case Type::Enterprise:
        return translate("Enterprise");
    case Type::Unknown:
        return translate("Unknown security");
    }
    return translate("Unknown security");
}

QString validate(Type type, const QString &password)
{
    if (password.contains(u'\n') || password.contains(u'\r'))
        return translate("The password cannot contain a newline");

    if (type == Type::WpaPersonal) {
        const bool passphrase = password.size() >= 8 && password.size() <= 63;
        const bool rawKey = password.size() == 64
            && std::all_of(password.cbegin(), password.cend(), [](QChar character) {
                   const ushort value = character.unicode();
                   return (value >= '0' && value <= '9') || (value >= 'a' && value <= 'f')
                       || (value >= 'A' && value <= 'F');
               });
        if (!passphrase && !rawKey)
            return translate("A WPA password must contain 8-63 characters or be a 64-digit hexadecimal key");
    } else if (type == Type::Wpa3Personal) {
        if (password.isEmpty() || password.size() > 63)
            return translate("A WPA3 password must contain 1-63 characters");
    } else if (type == Type::Wep) {
        const int size = password.size();
        const bool asciiKey = size == 5 || size == 13;
        const bool hexKey = (size == 10 || size == 26)
            && std::all_of(password.cbegin(), password.cend(), [](QChar character) {
                   const ushort value = character.unicode();
                   return (value >= '0' && value <= '9') || (value >= 'a' && value <= 'f')
                       || (value >= 'A' && value <= 'F');
               });
        if (!asciiKey && !hexKey)
            return translate("A WEP key must contain 5 or 13 characters, or 10 or 26 hexadecimal digits");
    }
    return {};
}

NMConnection *createConnection(const QString &ssid,
                               const QByteArray &ssidBytes,
                               const QString &password,
                               Type type,
                               bool hidden)
{
    NMConnection *connection = nm_simple_connection_new();

    auto *connectionSetting = NM_SETTING_CONNECTION(nm_setting_connection_new());
    const QByteArray connectionId = ssid.toUtf8();
    const QByteArray uuid = QUuid::createUuid().toString(QUuid::WithoutBraces).toUtf8();
    g_object_set(G_OBJECT(connectionSetting),
                 NM_SETTING_CONNECTION_ID,
                 connectionId.constData(),
                 NM_SETTING_CONNECTION_UUID,
                 uuid.constData(),
                 NM_SETTING_CONNECTION_TYPE,
                 NM_SETTING_WIRELESS_SETTING_NAME,
                 NM_SETTING_CONNECTION_AUTOCONNECT,
                 TRUE,
                 nullptr);
    const char *userName = g_get_user_name();
    if (userName && *userName)
        nm_setting_connection_add_permission(connectionSetting, "user", userName, nullptr);
    nm_connection_add_setting(connection, NM_SETTING(connectionSetting));

    auto *wirelessSetting = NM_SETTING_WIRELESS(nm_setting_wireless_new());
    GBytes *ssidValue = g_bytes_new(ssidBytes.constData(), static_cast<gsize>(ssidBytes.size()));
    g_object_set(G_OBJECT(wirelessSetting),
                 NM_SETTING_WIRELESS_SSID,
                 ssidValue,
                 NM_SETTING_WIRELESS_MODE,
                 NM_SETTING_WIRELESS_MODE_INFRA,
                 NM_SETTING_WIRELESS_HIDDEN,
                 hidden,
                 nullptr);
    g_bytes_unref(ssidValue);
    nm_connection_add_setting(connection, NM_SETTING(wirelessSetting));

    if (type != Type::Open) {
        auto *securitySetting = NM_SETTING_WIRELESS_SECURITY(nm_setting_wireless_security_new());
        const QByteArray encodedPassword = password.toUtf8();
        switch (type) {
        case Type::Wep:
            g_object_set(G_OBJECT(securitySetting),
                         NM_SETTING_WIRELESS_SECURITY_KEY_MGMT,
                         "none",
                         NM_SETTING_WIRELESS_SECURITY_WEP_KEY_TYPE,
                         NM_WEP_KEY_TYPE_KEY,
                         nullptr);
            nm_setting_wireless_security_set_wep_key(securitySetting, 0, encodedPassword.constData());
            break;
        case Type::WpaPersonal:
            g_object_set(G_OBJECT(securitySetting),
                         NM_SETTING_WIRELESS_SECURITY_KEY_MGMT,
                         "wpa-psk",
                         NM_SETTING_WIRELESS_SECURITY_PSK,
                         encodedPassword.constData(),
                         nullptr);
            break;
        case Type::Wpa3Personal:
            g_object_set(G_OBJECT(securitySetting),
                         NM_SETTING_WIRELESS_SECURITY_KEY_MGMT,
                         "sae",
                         NM_SETTING_WIRELESS_SECURITY_PSK,
                         encodedPassword.constData(),
                         nullptr);
            break;
        case Type::Owe:
            g_object_set(G_OBJECT(securitySetting),
                         NM_SETTING_WIRELESS_SECURITY_KEY_MGMT,
                         "owe",
                         nullptr);
            break;
        case Type::Enterprise:
        case Type::Unknown:
        case Type::Open:
            g_object_unref(securitySetting);
            g_object_unref(connection);
            return nullptr;
        }
        nm_connection_add_setting(connection, NM_SETTING(securitySetting));
    }

    auto *ipv4 = NM_SETTING_IP_CONFIG(nm_setting_ip4_config_new());
    g_object_set(G_OBJECT(ipv4), NM_SETTING_IP_CONFIG_METHOD, NM_SETTING_IP4_CONFIG_METHOD_AUTO, nullptr);
    nm_connection_add_setting(connection, NM_SETTING(ipv4));

    auto *ipv6 = NM_SETTING_IP_CONFIG(nm_setting_ip6_config_new());
    g_object_set(G_OBJECT(ipv6), NM_SETTING_IP_CONFIG_METHOD, NM_SETTING_IP6_CONFIG_METHOD_AUTO, nullptr);
    nm_connection_add_setting(connection, NM_SETTING(ipv6));
    return connection;
}

} // namespace WifiSecurity
