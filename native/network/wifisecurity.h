#pragma once

#include <QByteArray>
#include <QString>

// GLib has a public struct member named `signals`, while Qt defines `signals`
// as a keyword macro. Keep that collision local to this boundary header.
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
 * Wi-Fi security classification, validation and profile construction.
 *
 * This is deliberately independent of WifiManager so it can be unit-tested
 * without NetworkManager or a running daemon.
 */
namespace WifiSecurity {

enum class Type {
    Open = 0,
    Wep,
    WpaPersonal,
    Wpa3Personal,
    Owe,
    Enterprise,
    Unknown
};

Type forAccessPoint(NMAccessPoint *accessPoint);
Type forConnection(NMConnection *connection);
QString label(Type type);
QString validate(Type type, const QString &password);
NMConnection *createConnection(const QString &ssid,
                               const QByteArray &ssidBytes,
                               const QString &password,
                               Type type,
                               bool hidden);

} // namespace WifiSecurity
