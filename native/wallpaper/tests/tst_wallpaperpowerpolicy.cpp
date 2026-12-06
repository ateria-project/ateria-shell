#include "wallpaperpowerpolicy.h"

#include <QtTest>

class WallpaperPowerPolicyTest : public QObject
{
    Q_OBJECT

private slots:
    void defaultsAllowSoftwareTranscode();
    void batteryRequiresHardware();
    void powerSaverDisablesTranscode();
    void batteryOnlyAllowsPreferredSource();
};

void WallpaperPowerPolicyTest::defaultsAllowSoftwareTranscode()
{
    WallpaperPowerPolicy policy;
    QVERIFY(policy.canTranscode(false));
    QVERIFY(policy.canTranscode(true));
}

void WallpaperPowerPolicyTest::batteryRequiresHardware()
{
    WallpaperPowerPolicy policy;
    policy.setPowerState(false, true);
    QVERIFY(!policy.canTranscode(false));
    QVERIFY(policy.canTranscode(true));
}

void WallpaperPowerPolicyTest::powerSaverDisablesTranscode()
{
    WallpaperPowerPolicy policy;
    policy.setPowerState(true, false);
    QVERIFY(!policy.canTranscode(true));
}

void WallpaperPowerPolicyTest::batteryOnlyAllowsPreferredSource()
{
    WallpaperPowerPolicy policy;
    policy.setPowerState(false, true);
    QVERIFY(policy.allowsSource(QStringLiteral("preferred"), QStringLiteral("preferred")));
    QVERIFY(!policy.allowsSource(QStringLiteral("other"), QStringLiteral("preferred")));

    policy.setPowerState(false, false);
    QVERIFY(policy.allowsSource(QStringLiteral("other"), QStringLiteral("preferred")));
}

QTEST_GUILESS_MAIN(WallpaperPowerPolicyTest)

#include "tst_wallpaperpowerpolicy.moc"
