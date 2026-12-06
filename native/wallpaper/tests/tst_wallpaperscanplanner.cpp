#include "wallpaperscanplanner.h"

#include "wallpapercachecodec.h"

#include <QFile>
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

WallpaperEntry sourceEntry(const QString &path, int width, int height, const QString &frameRate)
{
    WallpaperEntry entry;
    entry.source = QUrl::fromLocalFile(path).toString();
    entry.localPath = path;
    entry.sourceSize = QFileInfo(path).size();
    entry.sourceModified = WallpaperCacheCodec::modifiedNanoseconds(path);
    entry.sourceWidth = width;
    entry.sourceHeight = height;
    entry.duration = 1.0;
    entry.sourceFrameRate = frameRate;
    return entry;
}

} // namespace

class WallpaperScanPlannerTest : public QObject
{
    Q_OBJECT

private slots:
    void keepsSmallVideosOriginal();
    void queuesDisplaySizedTranscode();
    void reusesMatchingCache();
    void rebuildForcesTranscode();
};

void WallpaperScanPlannerTest::keepsSmallVideosOriginal()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString source = directory.filePath(QStringLiteral("source.mp4"));
    writeBytes(source, "video");

    const WallpaperScanPlan plan = WallpaperScanPlanner::plan(
        sourceEntry(source, 320, 180, QStringLiteral("24")),
        1920,
        1080,
        false,
        directory.filePath(QStringLiteral("cache")),
        {});
    QCOMPARE(plan.entry.status, QStringLiteral("original"));
    QCOMPARE(plan.entry.playbackPath, source);
    QCOMPARE(plan.entry.targetWidth, 320);
    QCOMPARE(plan.entry.targetHeight, 180);
    QCOMPARE(plan.entry.thumbnailStatus, QStringLiteral("queued"));
    QVERIFY(plan.retainedVideo.isEmpty());
    QVERIFY(!plan.retainedThumbnail.isEmpty());
}

void WallpaperScanPlannerTest::queuesDisplaySizedTranscode()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString source = directory.filePath(QStringLiteral("source.mp4"));
    writeBytes(source, "video");

    const WallpaperScanPlan plan = WallpaperScanPlanner::plan(
        sourceEntry(source, 640, 360, QStringLiteral("60")),
        320,
        180,
        false,
        directory.filePath(QStringLiteral("cache")),
        {});
    QCOMPARE(plan.entry.status, QStringLiteral("queued"));
    QCOMPARE(plan.entry.targetWidth, 320);
    QCOMPARE(plan.entry.targetHeight, 180);
    QCOMPARE(plan.entry.targetFrameRate, QStringLiteral("30"));
    QVERIFY(plan.entry.playbackPath.endsWith(QStringLiteral(".mp4")));
}

void WallpaperScanPlannerTest::reusesMatchingCache()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString source = directory.filePath(QStringLiteral("source.mp4"));
    const QString cache = directory.filePath(QStringLiteral("cache.mp4"));
    writeBytes(source, "video");
    writeBytes(cache, "converted");

    WallpaperEntry cached = sourceEntry(source, 640, 360, QStringLiteral("24"));
    cached.status = QStringLiteral("ready");
    cached.targetWidth = 320;
    cached.targetHeight = 180;
    cached.targetFrameRate = QStringLiteral("24");
    cached.playbackPath = cache;

    const QJsonObject stored = WallpaperCacheCodec::storedEntry(cached);
    const WallpaperScanPlan plan = WallpaperScanPlanner::plan(
        sourceEntry(source, 640, 360, QStringLiteral("24")),
        320,
        180,
        false,
        directory.path(),
        stored);
    QCOMPARE(plan.entry.status, QStringLiteral("ready"));
    QCOMPARE(plan.entry.playbackPath, cache);
    QCOMPARE(plan.retainedVideo, cache);
}

void WallpaperScanPlannerTest::rebuildForcesTranscode()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString source = directory.filePath(QStringLiteral("source.mp4"));
    const QString cache = directory.filePath(QStringLiteral("cache.mp4"));
    writeBytes(source, "video");
    writeBytes(cache, "converted");

    WallpaperEntry cached = sourceEntry(source, 640, 360, QStringLiteral("24"));
    cached.status = QStringLiteral("ready");
    cached.targetWidth = 320;
    cached.targetHeight = 180;
    cached.targetFrameRate = QStringLiteral("24");
    cached.playbackPath = cache;
    const QJsonObject stored = WallpaperCacheCodec::storedEntry(cached);

    const WallpaperScanPlan plan = WallpaperScanPlanner::plan(
        sourceEntry(source, 640, 360, QStringLiteral("24")),
        320,
        180,
        true,
        directory.path(),
        stored);
    QCOMPARE(plan.entry.status, QStringLiteral("queued"));
    QVERIFY(plan.retainedVideo.isEmpty());
}

QTEST_GUILESS_MAIN(WallpaperScanPlannerTest)

#include "tst_wallpaperscanplanner.moc"
