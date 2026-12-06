#include "wallpaperprocesscommands.h"

#include "wallpaperimagecache.h"

#include <QStringList>

namespace WallpaperProcessCommands {

namespace {

constexpr double MaximumFrameRate = 30.0;

double frameRateValue(const QString &text)
{
    const QStringList parts = text.split(u'/');
    bool numeratorOk = false;
    bool denominatorOk = true;
    const double numerator = parts.value(0).toDouble(&numeratorOk);
    const double denominator = parts.size() > 1 ? parts.value(1).toDouble(&denominatorOk) : 1.0;
    if (!numeratorOk || !denominatorOk || numerator <= 0.0 || denominator <= 0.0)
        return 0.0;
    return numerator / denominator;
}

} // namespace

QStringList probeArguments(const QString &path)
{
    return {QStringLiteral("-v"),
            QStringLiteral("error"),
            QStringLiteral("-select_streams"),
            QStringLiteral("v:0"),
            QStringLiteral("-show_entries"),
            QStringLiteral("stream=width,height,avg_frame_rate,r_frame_rate:format=duration"),
            QStringLiteral("-of"),
            QStringLiteral("json"),
            path};
}

QStringList transcodeArguments(const WallpaperEntry &entry,
                               bool hardware,
                               const QString &hardwareDevice,
                               const QString &temporaryPath)
{
    QStringList arguments{QStringLiteral("-hide_banner"),
                          QStringLiteral("-loglevel"),
                          QStringLiteral("error"),
                          QStringLiteral("-y")};
    if (hardware) {
        arguments.append({QStringLiteral("-vaapi_device"),
                          hardwareDevice,
                          QStringLiteral("-hwaccel"),
                          QStringLiteral("vaapi"),
                          QStringLiteral("-hwaccel_device"),
                          hardwareDevice,
                          QStringLiteral("-hwaccel_output_format"),
                          QStringLiteral("vaapi"),
                          QStringLiteral("-i"),
                          entry.localPath,
                          QStringLiteral("-map"),
                          QStringLiteral("0:v:0"),
                          QStringLiteral("-an"),
                          QStringLiteral("-vf"),
                          QStringLiteral("scale_vaapi=w=%1:h=%2")
                              .arg(entry.targetWidth)
                              .arg(entry.targetHeight),
                          QStringLiteral("-c:v"),
                          QStringLiteral("h264_vaapi"),
                          QStringLiteral("-rc_mode"),
                          QStringLiteral("CQP"),
                          QStringLiteral("-qp"),
                          QStringLiteral("20"),
                          QStringLiteral("-profile:v"),
                          QStringLiteral("high")});
    } else {
        arguments.append({QStringLiteral("-i"),
                          entry.localPath,
                          QStringLiteral("-map"),
                          QStringLiteral("0:v:0"),
                          QStringLiteral("-an"),
                          QStringLiteral("-vf"),
                          QStringLiteral("scale=%1:%2")
                              .arg(entry.targetWidth)
                              .arg(entry.targetHeight),
                          QStringLiteral("-c:v"),
                          QStringLiteral("libx264"),
                          QStringLiteral("-preset"),
                          QStringLiteral("medium"),
                          QStringLiteral("-crf"),
                          QStringLiteral("20"),
                          QStringLiteral("-threads"),
                          QStringLiteral("1")});
    }
    if (frameRateValue(entry.sourceFrameRate) > MaximumFrameRate)
        arguments.append({QStringLiteral("-r"), QStringLiteral("30")});
    if (!hardware)
        arguments.append({QStringLiteral("-pix_fmt"), QStringLiteral("yuv420p")});
    arguments.append({QStringLiteral("-movflags"),
                      QStringLiteral("+faststart"),
                      QStringLiteral("-stats_period"),
                      QStringLiteral("0.1"),
                      QStringLiteral("-progress"),
                      QStringLiteral("pipe:1"),
                      QStringLiteral("-nostats"),
                      temporaryPath});
    return arguments;
}

QStringList thumbnailArguments(const QString &input, const QString &temporaryPath)
{
    return {QStringLiteral("-hide_banner"),
            QStringLiteral("-loglevel"),
            QStringLiteral("error"),
            QStringLiteral("-y"),
            QStringLiteral("-threads"),
            QStringLiteral("1"),
            QStringLiteral("-i"),
            input,
            QStringLiteral("-map"),
            QStringLiteral("0:v:0"),
            QStringLiteral("-an"),
            QStringLiteral("-frames:v"),
            QStringLiteral("1"),
            QStringLiteral("-vf"),
            QStringLiteral("scale=%1:-2:force_original_aspect_ratio=decrease")
                .arg(WallpaperImageCache::ThumbnailWidth),
            QStringLiteral("-q:v"),
            QStringLiteral("4"),
            temporaryPath};
}

} // namespace WallpaperProcessCommands
