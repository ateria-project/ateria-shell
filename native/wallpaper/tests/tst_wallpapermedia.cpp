#include "wallpapermedia.h"

#include <QtTest>

class WallpaperMediaTest : public QObject
{
    Q_OBJECT

private slots:
    void parsesFrameRates();
    void canonicalizesFractions();
    void normalizesFallbacks();
    void buildsStableVideoIdentity();
};

void WallpaperMediaTest::parsesFrameRates()
{
    QCOMPARE(WallpaperMedia::frameRateValue(QStringLiteral("24")), 24.0);
    QCOMPARE(WallpaperMedia::frameRateValue(QStringLiteral("60000/1001")), 60000.0 / 1001.0);
    QCOMPARE(WallpaperMedia::frameRateValue(QString()), 0.0);
    QCOMPARE(WallpaperMedia::frameRateValue(QStringLiteral("0/0")), 0.0);
    QCOMPARE(WallpaperMedia::frameRateValue(QStringLiteral("bad")), 0.0);
}

void WallpaperMediaTest::canonicalizesFractions()
{
    QCOMPARE(WallpaperMedia::canonicalFrameRate(QStringLiteral("60000/1001")),
             QStringLiteral("60000/1001"));
    QCOMPARE(WallpaperMedia::canonicalFrameRate(QStringLiteral("48/2")), QStringLiteral("24"));
    QCOMPARE(WallpaperMedia::canonicalFrameRate(QStringLiteral("24/1")), QStringLiteral("24"));
    QVERIFY(WallpaperMedia::canonicalFrameRate(QStringLiteral("0/0")).isEmpty());
}

void WallpaperMediaTest::normalizesFallbacks()
{
    QCOMPARE(WallpaperMedia::normalizedFrameRate(QStringLiteral("24/1"), QStringLiteral("30/1")),
             QStringLiteral("24"));
    QCOMPARE(WallpaperMedia::normalizedFrameRate(QStringLiteral("bad"), QStringLiteral("30/1")),
             QStringLiteral("30"));
    QVERIFY(WallpaperMedia::normalizedFrameRate(QStringLiteral("bad"), QStringLiteral("bad")).isEmpty());
}

void WallpaperMediaTest::buildsStableVideoIdentity()
{
    const QString first = WallpaperMedia::videoIdentity(QStringLiteral("/tmp/a.mp4"),
                                                       1,
                                                       2,
                                                       320,
                                                       180,
                                                       QStringLiteral("24"));
    const QString same = WallpaperMedia::videoIdentity(QStringLiteral("/tmp/a.mp4"),
                                                      1,
                                                      2,
                                                      320,
                                                      180,
                                                      QStringLiteral("24"));
    const QString changed = WallpaperMedia::videoIdentity(QStringLiteral("/tmp/a.mp4"),
                                                          1,
                                                          3,
                                                          320,
                                                          180,
                                                          QStringLiteral("24"));
    QCOMPARE(first, same);
    QVERIFY(first != changed);
    QCOMPARE(first.size(), 64);
}

QTEST_GUILESS_MAIN(WallpaperMediaTest)

#include "tst_wallpapermedia.moc"
