#include "wallpaperprocesscommands.h"

#include <QtTest>

namespace {

WallpaperEntry entry()
{
    WallpaperEntry value;
    value.localPath = QStringLiteral("/tmp/source.mp4");
    value.sourceFrameRate = QStringLiteral("24");
    value.targetWidth = 320;
    value.targetHeight = 180;
    return value;
}

bool hasArgument(const QStringList &arguments, const QString &value)
{
    return arguments.contains(value);
}

bool hasArgumentPair(const QStringList &arguments, const QString &key, const QString &value)
{
    const qsizetype index = arguments.indexOf(key);
    return index >= 0 && index + 1 < arguments.size() && arguments.at(index + 1) == value;
}

} // namespace

class WallpaperProcessCommandsTest : public QObject
{
    Q_OBJECT

private slots:
    void buildsProbeArguments();
    void buildsSoftwareTranscodeArguments();
    void buildsHardwareTranscodeArguments();
    void capsHighFrameRates();
    void buildsThumbnailArguments();
};

void WallpaperProcessCommandsTest::buildsProbeArguments()
{
    const QStringList args = WallpaperProcessCommands::probeArguments(QStringLiteral("/tmp/a.mp4"));
    QVERIFY(hasArgument(args, QStringLiteral("-show_entries")));
    QCOMPARE(args.last(), QStringLiteral("/tmp/a.mp4"));
}

void WallpaperProcessCommandsTest::buildsSoftwareTranscodeArguments()
{
    const QStringList args = WallpaperProcessCommands::transcodeArguments(
        entry(), false, {}, QStringLiteral("/tmp/out.mp4"));
    QVERIFY(hasArgument(args, QStringLiteral("libx264")));
    QVERIFY(hasArgument(args, QStringLiteral("yuv420p")));
    QVERIFY(hasArgument(args, QStringLiteral("scale=320:180")));
    QVERIFY(!hasArgument(args, QStringLiteral("h264_vaapi")));
    QVERIFY(hasArgument(args, QStringLiteral("/tmp/out.mp4")));
}

void WallpaperProcessCommandsTest::buildsHardwareTranscodeArguments()
{
    const QStringList args = WallpaperProcessCommands::transcodeArguments(
        entry(), true, QStringLiteral("/dev/dri/renderD128"), QStringLiteral("/tmp/out.mp4"));
    QVERIFY(hasArgument(args, QStringLiteral("h264_vaapi")));
    QVERIFY(hasArgument(args, QStringLiteral("scale_vaapi=w=320:h=180")));
    QVERIFY(hasArgumentPair(args, QStringLiteral("-vaapi_device"), QStringLiteral("/dev/dri/renderD128")));
    QVERIFY(!hasArgument(args, QStringLiteral("yuv420p")));
}

void WallpaperProcessCommandsTest::capsHighFrameRates()
{
    WallpaperEntry value = entry();
    value.sourceFrameRate = QStringLiteral("60000/1001");
    const QStringList capped = WallpaperProcessCommands::transcodeArguments(
        value, false, {}, QStringLiteral("/tmp/out.mp4"));
    QVERIFY(hasArgumentPair(capped, QStringLiteral("-r"), QStringLiteral("30")));

    value.sourceFrameRate = QStringLiteral("24");
    const QStringList normal = WallpaperProcessCommands::transcodeArguments(
        value, false, {}, QStringLiteral("/tmp/out.mp4"));
    QVERIFY(!normal.contains(QStringLiteral("-r")));
}

void WallpaperProcessCommandsTest::buildsThumbnailArguments()
{
    const QStringList args = WallpaperProcessCommands::thumbnailArguments(
        QStringLiteral("/tmp/in.mp4"), QStringLiteral("/tmp/thumb.jpg"));
    QVERIFY(hasArgumentPair(args, QStringLiteral("-frames:v"), QStringLiteral("1")));
    QVERIFY(hasArgument(args, QStringLiteral("/tmp/thumb.jpg")));
    QVERIFY(args.contains(QStringLiteral("scale=640:-2:force_original_aspect_ratio=decrease")));
}

QTEST_GUILESS_MAIN(WallpaperProcessCommandsTest)

#include "tst_wallpaperprocesscommands.moc"
