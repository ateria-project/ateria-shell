#include "wallpaperentry.h"

#include <QUrl>
#include <QtTest>

class WallpaperEntryTest : public QObject
{
    Q_OBJECT

private slots:
    void mapsCacheState();
    void hidesUnreadyThumbnail();
};

void WallpaperEntryTest::mapsCacheState()
{
    WallpaperEntry entry;
    entry.localPath = QStringLiteral("/tmp/wallpaper.mp4");
    entry.status = QStringLiteral("ready");
    entry.progress = 1.0;
    entry.playbackPath = QStringLiteral("/tmp/cache.mp4");
    entry.thumbnailStatus = QStringLiteral("ready");
    entry.thumbnailPath = QStringLiteral("/tmp/thumb.jpg");
    entry.error = QString();

    const QVariantMap value = entry.toVariant();
    QCOMPARE(value.value(QStringLiteral("localPath")).toString(), entry.localPath);
    QCOMPARE(value.value(QStringLiteral("status")).toString(), QStringLiteral("ready"));
    QCOMPARE(value.value(QStringLiteral("progress")).toDouble(), 1.0);
    QCOMPARE(QUrl(value.value(QStringLiteral("playbackSource")).toString()).toLocalFile(),
             entry.playbackPath);
    QCOMPARE(QUrl(value.value(QStringLiteral("thumbnailSource")).toString()).toLocalFile(),
             entry.thumbnailPath);
}

void WallpaperEntryTest::hidesUnreadyThumbnail()
{
    WallpaperEntry entry;
    entry.thumbnailStatus = QStringLiteral("generating");
    entry.thumbnailPath = QStringLiteral("/tmp/thumb.jpg");
    QCOMPARE(entry.toVariant().value(QStringLiteral("thumbnailSource")).toString(), QString());

    entry.playbackPath.clear();
    QCOMPARE(entry.toVariant().value(QStringLiteral("playbackSource")).toString(), QString());
}

QTEST_GUILESS_MAIN(WallpaperEntryTest)

#include "tst_wallpaperentry.moc"
