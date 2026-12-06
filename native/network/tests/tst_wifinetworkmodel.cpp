#include "wifinetworkmodel.h"
#include "wifisecurity.h"

#include <QSignalSpy>
#include <QtTest>

namespace {

WifiNetworkEntry entry(const QString &id,
                       const QString &ssid,
                       int strength,
                       const QString &connectionPath = {})
{
    WifiNetworkEntry value;
    value.id = id;
    value.ssid = ssid;
    value.ssidBytes = ssid.toUtf8();
    value.strength = strength;
    value.security = 2;
    value.securityName = QStringLiteral("WPA2");
    value.known = true;
    value.connected = strength > 80;
    value.autoconnect = true;
    value.frequency = 5180;
    value.bssid = QStringLiteral("aa:bb:cc:dd:ee:ff");
    value.deviceName = QStringLiteral("wlan0");
    value.profileUuid = id;
    value.accessPointPath = QStringLiteral("/ap/") + id;
    value.connectionPath = connectionPath;
    return value;
}

} // namespace

class WifiNetworkModelTest : public QObject
{
    Q_OBJECT

private slots:
    void exposesRoles();
    void appliesGranularReplacement();
    void validatesSecurityPasswords();
    void labelsSecurity();
};

void WifiNetworkModelTest::exposesRoles()
{
    WifiNetworkModel model;
    model.replace({entry(QStringLiteral("a"), QStringLiteral("Alpha"), 90),
                   entry(QStringLiteral("b"), QStringLiteral("Beta"), 40)});

    QCOMPARE(model.rowCount(), 2);
    const QModelIndex first = model.index(0, 0);
    QCOMPARE(model.data(first, WifiNetworkModel::NetworkIdRole).toString(), QStringLiteral("a"));
    QCOMPARE(model.data(first, WifiNetworkModel::SsidRole).toString(), QStringLiteral("Alpha"));
    QCOMPARE(model.data(first, WifiNetworkModel::StrengthRole).toInt(), 90);
    QCOMPARE(model.data(first, WifiNetworkModel::KnownRole).toBool(), true);
    QCOMPARE(model.data(first, WifiNetworkModel::ConnectedRole).toBool(), true);
    QCOMPARE(model.data(model.index(1, 0), WifiNetworkModel::ConnectedRole).toBool(), false);
}

void WifiNetworkModelTest::appliesGranularReplacement()
{
    WifiNetworkModel model;
    QSignalSpy countSpy(&model, &WifiNetworkModel::countChanged);
    QSignalSpy insertedSpy(&model, &QAbstractItemModel::rowsInserted);
    QSignalSpy removedSpy(&model, &QAbstractItemModel::rowsRemoved);
    QSignalSpy movedSpy(&model, &QAbstractItemModel::rowsMoved);
    QSignalSpy changedSpy(&model, &QAbstractItemModel::dataChanged);

    model.replace({entry(QStringLiteral("a"), QStringLiteral("Alpha"), 30),
                   entry(QStringLiteral("b"), QStringLiteral("Beta"), 40)});
    QCOMPARE(model.rowCount(), 2);
    QVERIFY(insertedSpy.count() > 0);
    QCOMPARE(countSpy.count(), 1);

    // Identical rows must not produce a change signal.
    changedSpy.clear();
    model.replace({entry(QStringLiteral("a"), QStringLiteral("Alpha"), 30),
                   entry(QStringLiteral("b"), QStringLiteral("Beta"), 40)});
    QCOMPARE(changedSpy.count(), 0);

    // Strength changes only the matching row.
    changedSpy.clear();
    model.replace({entry(QStringLiteral("a"), QStringLiteral("Alpha"), 80),
                   entry(QStringLiteral("b"), QStringLiteral("Beta"), 40)});
    QCOMPARE(model.data(model.index(0, 0), WifiNetworkModel::StrengthRole).toInt(), 80);
    QVERIFY(changedSpy.count() > 0);

    // Reordering uses move signals and preserves both rows.
    movedSpy.clear();
    model.replace({entry(QStringLiteral("b"), QStringLiteral("Beta"), 40),
                   entry(QStringLiteral("a"), QStringLiteral("Alpha"), 80)});
    QCOMPARE(model.data(model.index(0, 0), WifiNetworkModel::NetworkIdRole).toString(),
             QStringLiteral("b"));
    QCOMPARE(model.data(model.index(1, 0), WifiNetworkModel::NetworkIdRole).toString(),
             QStringLiteral("a"));
    QVERIFY(movedSpy.count() > 0);

    // Removing a row keeps the other row addressable.
    removedSpy.clear();
    model.replace({entry(QStringLiteral("b"), QStringLiteral("Beta"), 40)});
    QCOMPARE(model.rowCount(), 1);
    QCOMPARE(model.data(model.index(0, 0), WifiNetworkModel::NetworkIdRole).toString(),
             QStringLiteral("b"));
    QVERIFY(removedSpy.count() > 0);
}

void WifiNetworkModelTest::validatesSecurityPasswords()
{
    using WifiSecurity::Type;
    QVERIFY(WifiSecurity::validate(Type::WpaPersonal, QStringLiteral("short")).isEmpty() == false);
    QVERIFY(WifiSecurity::validate(Type::WpaPersonal, QStringLiteral("12345678")).isEmpty());
    QVERIFY(WifiSecurity::validate(Type::WpaPersonal, QStringLiteral("1234567")).isEmpty() == false);
    QVERIFY(WifiSecurity::validate(Type::Wpa3Personal, QString()).isEmpty() == false);
    QVERIFY(WifiSecurity::validate(Type::Wpa3Personal, QStringLiteral("secret")).isEmpty());
    QVERIFY(WifiSecurity::validate(Type::Wep, QStringLiteral("12345")).isEmpty());
    QVERIFY(WifiSecurity::validate(Type::Wep, QStringLiteral("1234")).isEmpty() == false);
    QVERIFY(WifiSecurity::validate(Type::Open, QStringLiteral("anything")).isEmpty());
    QVERIFY(WifiSecurity::validate(Type::WpaPersonal, QStringLiteral("line\nbreak")).isEmpty() == false);
}

void WifiNetworkModelTest::labelsSecurity()
{
    using WifiSecurity::Type;
    QCOMPARE(WifiSecurity::label(Type::Open), QStringLiteral("Open"));
    QCOMPARE(WifiSecurity::label(Type::WpaPersonal), QStringLiteral("WPA/WPA2 Personal"));
    QCOMPARE(WifiSecurity::label(Type::Wpa3Personal), QStringLiteral("WPA3 Personal"));
    QCOMPARE(WifiSecurity::label(Type::Owe), QStringLiteral("Enhanced Open"));
    QCOMPARE(WifiSecurity::label(Type::Enterprise), QStringLiteral("Enterprise"));
}

QTEST_GUILESS_MAIN(WifiNetworkModelTest)

#include "tst_wifinetworkmodel.moc"
