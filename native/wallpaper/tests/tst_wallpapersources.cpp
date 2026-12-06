#include "wallpapersources.h"

#include <QtTest>

class WallpaperSourcesTest : public QObject
{
    Q_OBJECT

private slots:
    void classifiesSources();
    void normalizesScanList();
};

void WallpaperSourcesTest::classifiesSources()
{
    QVERIFY(WallpaperSources::isVideo(QStringLiteral("/tmp/a.MP4")));
    QVERIFY(WallpaperSources::isVideo(QStringLiteral("file:///tmp/a.webm")));
    QVERIFY(WallpaperSources::isVideo(QStringLiteral("/tmp/a.mkv")));
    QVERIFY(WallpaperSources::isVideo(QStringLiteral("/tmp/a.gif")));
    QVERIFY(!WallpaperSources::isVideo(QStringLiteral("/tmp/a.jpg")));
    QVERIFY(WallpaperSources::isImage(QStringLiteral("/tmp/a.JPG")));
    QVERIFY(WallpaperSources::isImage(QStringLiteral("file:///tmp/a.webp")));
    QVERIFY(!WallpaperSources::isImage(QStringLiteral("/tmp/a.mp4")));
    QCOMPARE(WallpaperSources::localPath(QStringLiteral("file:///tmp/a%20b.png")),
             QStringLiteral("/tmp/a b.png"));
}

void WallpaperSourcesTest::normalizesScanList()
{
    const QStringList result = WallpaperSources::uniqueVideoSources({
        QStringLiteral("/tmp/a.mp4"),
        QStringLiteral("/tmp/b.jpg"),
        QStringLiteral("/tmp/a.mp4"),
        QStringLiteral("/tmp/c.webm"),
        12,
    });
    QCOMPARE(result, QStringList({QStringLiteral("/tmp/a.mp4"), QStringLiteral("/tmp/c.webm")}));
}

QTEST_GUILESS_MAIN(WallpaperSourcesTest)

#include "tst_wallpapersources.moc"
