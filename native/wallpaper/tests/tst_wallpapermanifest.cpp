#include "wallpapermanifest.h"

#include <QFile>
#include <QJsonDocument>
#include <QTemporaryDir>
#include <QtTest>

class WallpaperManifestTest : public QObject
{
    Q_OBJECT

private slots:
    void missingFileIsEmpty();
    void roundTrip();
    void rejectsCorruptFile();
    void rejectsIncompatibleVersion();
};

void WallpaperManifestTest::missingFileIsEmpty()
{
    QTemporaryDir dir;
    QVERIFY(dir.isValid());
    WallpaperManifest manifest;
    manifest.setDirectory(dir.path());
    QVERIFY(manifest.load());
    QVERIFY(manifest.entries().isEmpty());
}

void WallpaperManifestTest::roundTrip()
{
    QTemporaryDir dir;
    QVERIFY(dir.isValid());

    WallpaperManifest first;
    first.setDirectory(dir.path());
    QVERIFY(first.load());
    first.setEntries({{QStringLiteral("/wallpapers/a.mp4"),
                       QJsonObject{{QStringLiteral("sourceSize"), 42}}}});
    QVERIFY(first.save());

    WallpaperManifest second;
    second.setDirectory(dir.path());
    QVERIFY(second.load());
    QCOMPARE(second.entries().size(), 1);
    QCOMPARE(second.entries()
                 .value(QStringLiteral("/wallpapers/a.mp4"))
                 .toObject()
                 .value(QStringLiteral("sourceSize"))
                 .toInt(),
             42);
}

void WallpaperManifestTest::rejectsCorruptFile()
{
    QTemporaryDir dir;
    QVERIFY(dir.isValid());
    QFile file(dir.filePath(QStringLiteral("manifest.json")));
    QVERIFY(file.open(QIODevice::WriteOnly));
    file.write("not json");
    file.close();

    WallpaperManifest manifest;
    manifest.setDirectory(dir.path());
    QVERIFY(!manifest.load());
    QVERIFY(!manifest.lastError().isEmpty());
}

void WallpaperManifestTest::rejectsIncompatibleVersion()
{
    QTemporaryDir dir;
    QVERIFY(dir.isValid());
    QFile file(dir.filePath(QStringLiteral("manifest.json")));
    QVERIFY(file.open(QIODevice::WriteOnly));
    file.write(QJsonDocument(QJsonObject{{QStringLiteral("version"), 0},
                                         {QStringLiteral("entries"), QJsonObject{}}})
                   .toJson(QJsonDocument::Compact));
    file.close();

    WallpaperManifest manifest;
    manifest.setDirectory(dir.path());
    QVERIFY(!manifest.load());
    QVERIFY(!manifest.lastError().isEmpty());
}

QTEST_GUILESS_MAIN(WallpaperManifestTest)

#include "tst_wallpapermanifest.moc"
