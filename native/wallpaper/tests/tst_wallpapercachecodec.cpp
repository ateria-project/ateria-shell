#include "wallpapercachecodec.h"

#include <QFile>
#include <QJsonObject>
#include <QUrl>
#include <QTemporaryDir>
#include <QtTest>

namespace {

void writeBytes(const QString &path, const QByteArray &data)
{
    QFile file(path);
    QVERIFY(file.open(QIODevice::WriteOnly));
    file.write(data);
    file.close();
}

WallpaperEntry benchmarkEntry(const QString &sourcePath, const QString &cachePath)
{
    WallpaperEntry entry;
    entry.source = QUrl::fromLocalFile(sourcePath).toString();
    entry.localPath = sourcePath;
    entry.status = QStringLiteral("ready");
    entry.playbackPath = cachePath;
    entry.sourceSize = QFileInfo(sourcePath).size();
    entry.sourceModified = WallpaperCacheCodec::modifiedNanoseconds(sourcePath);
    entry.sourceWidth = 640;
    entry.sourceHeight = 360;
    entry.duration = 1.0;
    entry.sourceFrameRate = QStringLiteral("24");
    entry.targetWidth = 320;
    entry.targetHeight = 180;
    entry.targetFrameRate = QStringLiteral("24");
    return entry;
}

} // namespace

class WallpaperCacheCodecTest : public QObject
{
    Q_OBJECT

private slots:
    void roundTripsStoredEntry();
    void rejectsStaleSource();
    void validatesCacheFile();
};

void WallpaperCacheCodecTest::roundTripsStoredEntry()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString source = directory.filePath(QStringLiteral("source.mp4"));
    const QString cache = directory.filePath(QStringLiteral("cache.mp4"));
    writeBytes(source, "source");
    writeBytes(cache, "cache");

    const WallpaperEntry entry = benchmarkEntry(source, cache);
    const QJsonObject stored = WallpaperCacheCodec::storedEntry(entry);
    const auto decoded = WallpaperCacheCodec::entryFromManifest(
        entry.source, QFileInfo(source), stored);
    QVERIFY(decoded.has_value());
    QCOMPARE(decoded->source, entry.source);
    QCOMPARE(decoded->sourceWidth, 640);
    QCOMPARE(decoded->duration, 1.0);
    QCOMPARE(decoded->sourceFrameRate, QStringLiteral("24"));
    QCOMPARE(stored.value(QStringLiteral("cachePath")).toString(), cache);
}

void WallpaperCacheCodecTest::rejectsStaleSource()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString source = directory.filePath(QStringLiteral("source.mp4"));
    writeBytes(source, "source");

    const WallpaperEntry entry = benchmarkEntry(source, source);
    const QJsonObject stored = WallpaperCacheCodec::storedEntry(entry);

    writeBytes(source, "changed source");
    QVERIFY(!WallpaperCacheCodec::entryFromManifest(entry.source, QFileInfo(source), stored).has_value());

    QJsonObject invalid = stored;
    invalid.insert(QStringLiteral("duration"), 0.0);
    QVERIFY(!WallpaperCacheCodec::entryFromManifest(entry.source, QFileInfo(source), invalid).has_value());
}

void WallpaperCacheCodecTest::validatesCacheFile()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString source = directory.filePath(QStringLiteral("source.mp4"));
    const QString cache = directory.filePath(QStringLiteral("cache.mp4"));
    writeBytes(source, "source");
    writeBytes(cache, "cache");

    const WallpaperEntry entry = benchmarkEntry(source, cache);
    const QJsonObject stored = WallpaperCacheCodec::storedEntry(entry);
    QVERIFY(WallpaperCacheCodec::storedCacheMatches(stored, cache));
    QVERIFY(!WallpaperCacheCodec::storedCacheMatches(stored, source));
}

QTEST_GUILESS_MAIN(WallpaperCacheCodecTest)

#include "tst_wallpapercachecodec.moc"
