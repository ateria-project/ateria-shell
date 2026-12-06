#include "wallpaperimagecache.h"

#include <QDir>
#include <QFile>
#include <QImage>
#include <QTemporaryDir>
#include <QtTest>

class WallpaperImageCacheTest : public QObject
{
    Q_OBJECT

private slots:
    void computesTargetDimensions();
    void preparesAndReusesDisplayCache();
    void keepsSmallImagesUnchanged();
    void reportsMissingSource();
};

void WallpaperImageCacheTest::computesTargetDimensions()
{
    QCOMPARE(WallpaperImageCache::targetDimensions(640, 400, 320, 180, false),
             QSize(320, 200));
    QCOMPARE(WallpaperImageCache::targetDimensions(640, 400, 1280, 720, false),
             QSize(640, 400));
    QCOMPARE(WallpaperImageCache::targetDimensions(0, 400, 320, 180, false), QSize());
    QCOMPARE(WallpaperImageCache::targetDimensions(641, 401, 320, 200, true),
             QSize(320, 200));
}

void WallpaperImageCacheTest::preparesAndReusesDisplayCache()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString sourcePath = directory.filePath(QStringLiteral("source.jpg"));
    QImage source(640, 400, QImage::Format_RGB32);
    source.fill(Qt::magenta);
    QVERIFY(source.save(sourcePath, "jpg"));

    const QString cachePath = directory.filePath(QStringLiteral("images"));
    const QVariantMap first = WallpaperImageCache::prepare(sourcePath, cachePath, 320, 180);
    QVERIFY(first.value(QStringLiteral("error")).toString().isEmpty());
    const QString cached = first.value(QStringLiteral("playbackPath")).toString();
    QVERIFY(cached != sourcePath);
    QCOMPARE(QImage(cached).size(), QSize(320, 200));

    const QVariantMap second = WallpaperImageCache::prepare(sourcePath, cachePath, 320, 180);
    QCOMPARE(second.value(QStringLiteral("playbackPath")).toString(), cached);
}

void WallpaperImageCacheTest::keepsSmallImagesUnchanged()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString sourcePath = directory.filePath(QStringLiteral("source.png"));
    QImage source(320, 200, QImage::Format_RGB32);
    source.fill(Qt::darkCyan);
    QVERIFY(source.save(sourcePath, "png"));

    const QVariantMap result = WallpaperImageCache::prepare(sourcePath,
                                                            directory.filePath(QStringLiteral("images")),
                                                            1920,
                                                            1080);
    QCOMPARE(result.value(QStringLiteral("playbackPath")).toString(), sourcePath);
    QCOMPARE(result.value(QStringLiteral("generated")).toBool(), false);
}

void WallpaperImageCacheTest::reportsMissingSource()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QVariantMap result = WallpaperImageCache::prepare(directory.filePath(QStringLiteral("missing.jpg")),
                                                            directory.filePath(QStringLiteral("images")),
                                                            320,
                                                            180);
    QVERIFY(!result.value(QStringLiteral("error")).toString().isEmpty());
}

QTEST_GUILESS_MAIN(WallpaperImageCacheTest)

#include "tst_wallpaperimagecache.moc"
