#include "wallpapermanager.h"
#include "wallpapermanifest.h"
#include "wallpaperimagecache.h"
#include "wallpaperpowerpolicy.h"
#include "wallpaperentry.h"
#include "wallpapercachecodec.h"
#include "wallpaperprocesscommands.h"
#include "wallpapersources.h"
#include "wallpapermedia.h"
#include "wallpaperscanplanner.h"
#include "processscheduler.h"

#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDateTime>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QFutureWatcher>
#include <QImage>
#include <QImageReader>
#include <QImageWriter>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QSaveFile>
#include <QSet>
#include <QStandardPaths>
#include <QTimer>
#include <QUrl>
#include <QtConcurrentRun>

#include <algorithm>
#include <cstdio>
#include <cmath>
#include <functional>
#include <numeric>
#include <optional>

#include <sys/stat.h>

namespace {

constexpr int ManifestVersion = 1;
constexpr int VideoCacheVersion = 1;

QString fileUrl(const QString &path)
{
    return QUrl::fromLocalFile(path).toString(QUrl::FullyEncoded);
}

bool isNonemptyFile(const QString &path)
{
    const QFileInfo info(path);
    return info.isFile() && info.size() > 0;
}

bool replaceFile(const QString &source, const QString &destination)
{
    const QByteArray encodedSource = QFile::encodeName(source);
    const QByteArray encodedDestination = QFile::encodeName(destination);
    return ::rename(encodedSource.constData(), encodedDestination.constData()) == 0;
}

qint64 modifiedNanoseconds(const QString &path)
{
    struct stat metadata {};
    const QByteArray encodedPath = QFile::encodeName(path);
    if (::stat(encodedPath.constData(), &metadata) != 0)
        return 0;
    return static_cast<qint64>(metadata.st_mtim.tv_sec) * 1'000'000'000
        + static_cast<qint64>(metadata.st_mtim.tv_nsec);
}

QString vaapiDevice()
{
    QDir dri(QStringLiteral("/dev/dri"));
    const QFileInfoList devices = dri.entryInfoList({QStringLiteral("renderD*")},
                                                    QDir::System | QDir::Files,
                                                    QDir::Name);
    for (const QFileInfo &device : devices) {
        const QFileInfo driver(QStringLiteral("/sys/class/drm/%1/device/driver").arg(device.fileName()));
        const QString name = QFileInfo(driver.canonicalFilePath()).fileName();
        if (name == QStringLiteral("amdgpu") || name == QStringLiteral("i915")
            || name == QStringLiteral("xe")) {
            return device.absoluteFilePath();
        }
    }
    return {};
}

} // namespace

class WallpaperManager::Private
{
public:
    using Entry = WallpaperEntry;

    struct Request {
        QStringList sources;
        int width = 1920;
        int height = 1080;
        QString preferred;
        bool rebuild = false;
    };

    struct ImageRequest {
        QString sourceUrl;
        QString localPath;
        int width = 1920;
        int height = 1080;
    };

    enum class Job : quint8 {
        None,
        DetectHardware,
        ProbeSource,
        Transcode,
        Thumbnail,
    };

    explicit Private(WallpaperManager *manager)
        : q(manager)
    {
        reconcileTimer.setSingleShot(true);
        reconcileTimer.setInterval(250);
        imageTimer.setSingleShot(true);
        imageTimer.setInterval(50);
        jobTimer.setSingleShot(true);
        jobWatchdog.setSingleShot(true);

        QObject::connect(&jobWatchdog, &QTimer::timeout, q, [this] {
            if (job == Job::None)
                return;
            timedOutJob = job;
            if (process.state() != QProcess::NotRunning)
                process.kill();
            else
                finishProcess(-1);
        });

        QObject::connect(&reconcileTimer, &QTimer::timeout, q, [this] {
            beginScan();
            updateBusy();
        });
        QObject::connect(&imageTimer, &QTimer::timeout, q, [this] {
            beginImagePreparation();
            updateBusy();
        });
        QObject::connect(&jobTimer, &QTimer::timeout, q, [this] {
            startNextJob();
            updateBusy();
        });
        QObject::connect(&process, &QProcess::readyReadStandardOutput, q, [this] {
            consumeProcessOutput();
        });
        QObject::connect(&process, &QProcess::readyReadStandardError, q, [this] {
            standardError.append(process.readAllStandardError());
        });
        QObject::connect(&process,
                         qOverload<int, QProcess::ExitStatus>(&QProcess::finished),
                         q,
                         [this](int exitCode, QProcess::ExitStatus) { finishProcess(exitCode); });
        QObject::connect(&process, &QProcess::errorOccurred, q, [this](QProcess::ProcessError error) {
            if (error == QProcess::FailedToStart)
                QTimer::singleShot(0, q, [this] { finishProcess(-1); });
        });
        QObject::connect(&imageWatcher, &QFutureWatcher<QVariantMap>::finished, q, [this] {
            finishImagePreparation();
        });
    }

    ~Private()
    {
        jobWatchdog.stop();
        QObject::disconnect(&process, nullptr, q, nullptr);
        QObject::disconnect(&imageWatcher, nullptr, q, nullptr);
        if (process.state() != QProcess::NotRunning) {
            // Terminate gracefully, then force only if it does not exit quickly.
            // Keep both waits bounded so closing the shell cannot hang on a
            // wedged ffmpeg/ffprobe process.
            process.terminate();
            if (!process.waitForFinished(200)) {
                process.kill();
                process.waitForFinished(200);
            }
        }
        if (imageWatcher.isRunning())
            imageWatcher.cancel();
    }

    WallpaperManager *q;
    QTimer reconcileTimer;
    QTimer imageTimer;
    QTimer jobTimer;
    QTimer jobWatchdog;
    QProcess process;
    QFutureWatcher<QVariantMap> imageWatcher;

    QString videoCachePath;
    QString imageCachePath;
    WallpaperManifest manifest{ManifestVersion};
    WallpaperPowerPolicy power;
    bool hardwareAvailable = false;
    bool hardwareChecked = false;
    QString hardwareDevice;
    bool lastBusy = false;
    int revision = 0;

    std::optional<Request> pendingRequest;
    Request scanRequest;
    bool scanActive = false;
    qsizetype scanIndex = 0;
    QJsonObject previousManifestEntries;
    QJsonObject newManifestEntries;
    QHash<QString, Entry> scanEntries;
    QSet<QString> retainedVideos;
    QSet<QString> retainedThumbnails;
    QString activeProbeSource;

    QHash<QString, Entry> entries;
    QHash<QString, QVariantMap> imageEntries;
    QStringList imageEntryOrder;
    QStringList knownSources;
    QString preferredSource;
    QList<QString> transcodeQueue;
    QList<QString> thumbnailQueue;
    int consecutiveThumbnails = 0;
    bool startupGracePending = true;
    bool expedited = false;

    Job job = Job::None;
    Job timedOutJob = Job::None;
    QString activeSource;
    QString activeTemporaryPath;
    bool hardwareAttempt = false;
    bool processFinishHandled = false;
    bool processCancelled = false;
    QByteArray standardOutput;
    QByteArray standardError;
    QByteArray lineBuffer;
    qint64 lastProgressUpdate = 0;

    std::optional<ImageRequest> pendingImage;
    std::optional<ImageRequest> activeImage;

    bool canTranscode() const
    {
        return power.canTranscode(hardwareAvailable);
    }

    bool busy() const
    {
        return scanActive || process.state() != QProcess::NotRunning || imageWatcher.isRunning()
            || reconcileTimer.isActive() || imageTimer.isActive() || jobTimer.isActive();
    }

    void updateBusy()
    {
        const bool current = busy();
        if (lastBusy == current)
            return;
        lastBusy = current;
        emit q->busyChanged();
    }

    void bumpRevision()
    {
        ++revision;
        emit q->revisionChanged();
    }

    void updateEntry(const QString &source, const std::function<void(Entry &)> &change)
    {
        auto iterator = entries.find(source);
        if (iterator == entries.end())
            return;
        change(iterator.value());
        bumpRevision();
    }

    QJsonObject loadManifest()
    {
        if (!manifest.load()) {
            if (!manifest.lastError().isEmpty())
                qWarning().noquote() << "WallpaperManager:" << manifest.lastError();
            return {};
        }
        return QJsonObject{{QStringLiteral("version"), ManifestVersion},
                           {QStringLiteral("entries"), manifest.entries()}};
    }

    void saveManifest(const QJsonObject &manifestEntries)
    {
        manifest.setEntries(manifestEntries);
        if (!manifest.save())
            qWarning().noquote() << "WallpaperManager:" << manifest.lastError();
    }

    std::optional<Entry> entryFromManifest(const QString &source,
                                           const QFileInfo &sourceInfo,
                                           const QJsonObject &stored) const
    {
        return WallpaperCacheCodec::entryFromManifest(source, sourceInfo, stored);
    }

    QJsonObject storedEntry(const Entry &entry) const
    {
        return WallpaperCacheCodec::storedEntry(entry);
    }

    bool storedCacheMatches(const QJsonObject &stored, const QString &path) const
    {
        return WallpaperCacheCodec::storedCacheMatches(stored, path);
    }

    void startCommand(const QString &program, QStringList arguments, bool lowPriority)
    {
        processFinishHandled = false;
        standardOutput.clear();
        standardError.clear();
        lineBuffer.clear();
        process.setProcessChannelMode(QProcess::SeparateChannels);

        Ateria::setBackgroundScheduling(process, lowPriority, 19);
        process.start(program, std::move(arguments), QIODevice::ReadOnly);
        const int timeoutOverride = qEnvironmentVariableIntValue("ATERIA_WALLPAPER_JOB_TIMEOUT_MS");
        jobWatchdog.start(timeoutOverride > 0
                              ? timeoutOverride
                              : (job == Job::Transcode ? 10 * 60 * 1000 : 30 * 1000));
        updateBusy();
    }

    void detectHardware()
    {
        hardwareDevice = vaapiDevice();
        const QString ffmpeg = QStandardPaths::findExecutable(QStringLiteral("ffmpeg"));
        if (hardwareDevice.isEmpty() || ffmpeg.isEmpty()) {
            hardwareChecked = true;
            hardwareAvailable = false;
            continueScanAfterDetection();
            return;
        }
        job = Job::DetectHardware;
        startCommand(ffmpeg, {QStringLiteral("-hide_banner"), QStringLiteral("-encoders")}, true);
    }

    void continueScanAfterDetection()
    {
        processNextScanSource();
        updateBusy();
    }

    void beginScan()
    {
        if (!pendingRequest || process.state() != QProcess::NotRunning || scanActive)
            return;

        scanRequest = *pendingRequest;
        pendingRequest.reset();
        scanActive = true;
        scanIndex = 0;
        scanEntries.clear();
        retainedVideos.clear();
        retainedThumbnails.clear();
        newManifestEntries = {};

        QDir().mkpath(videoCachePath);
        QDir().mkpath(QDir(videoCachePath).filePath(QStringLiteral("thumbnails")));
        const QJsonObject manifest = loadManifest();
        previousManifestEntries = manifest.value(QStringLiteral("entries")).toObject();

        if (scanRequest.rebuild) {
            WallpaperImageCache::removeMatchingFiles(videoCachePath,
                                {QStringLiteral("*.mp4"), QStringLiteral("*.partial.*")});
            WallpaperImageCache::removeMatchingFiles(QDir(videoCachePath).filePath(QStringLiteral("thumbnails")),
                                {QStringLiteral("*.jpg"), QStringLiteral("*.partial.*")});
        }

        if (scanRequest.sources.isEmpty())
            finishScan();
        else if (!hardwareChecked)
            detectHardware();
        else
            processNextScanSource();
        updateBusy();
    }

    void processNextScanSource()
    {
        while (scanActive) {
            // Do not spend time probing the rest of a snapshot that has already
            // been superseded. finishScan() preserves metadata discovered so far
            // and immediately starts the current request.
            if (pendingRequest || scanIndex >= scanRequest.sources.size()) {
                finishScan();
                return;
            }

            const QString source = scanRequest.sources.at(scanIndex);
            const QString path = WallpaperManager::localPath(source);
            const QFileInfo info(path);
            const QJsonObject stored = previousManifestEntries.value(path).toObject();
            if (!info.isFile()) {
                Entry entry;
                entry.source = source;
                entry.localPath = path;
                entry.status = QStringLiteral("invalid");
                entry.error = QCoreApplication::translate("WallpaperManager", "The wallpaper video no longer exists.");
                scanEntries.insert(source, entry);
                ++scanIndex;
                continue;
            }

            const std::optional<Entry> cachedMetadata = entryFromManifest(source, info, stored);
            if (cachedMetadata) {
                finishScannedSource(*cachedMetadata, stored, false);
                continue;
            }

            const QString ffprobe = QStandardPaths::findExecutable(QStringLiteral("ffprobe"));
            if (ffprobe.isEmpty()) {
                Entry entry;
                entry.source = source;
                entry.localPath = path;
                entry.status = QStringLiteral("invalid");
                entry.error = QCoreApplication::translate("WallpaperManager", "FFmpeg video support is not installed.");
                scanEntries.insert(source, entry);
                ++scanIndex;
                continue;
            }

            activeProbeSource = source;
            job = Job::ProbeSource;
            startCommand(ffprobe, WallpaperProcessCommands::probeArguments(path), true);
            return;
        }
    }

    void finishScannedSource(Entry entry, const QJsonObject &stored, bool advance = true)
    {
        const WallpaperScanPlan plan = WallpaperScanPlanner::plan(entry,
                                                                  scanRequest.width,
                                                                  scanRequest.height,
                                                                  scanRequest.rebuild,
                                                                  videoCachePath,
                                                                  stored);
        Entry planned = plan.entry;
        if (!plan.retainedVideo.isEmpty())
            retainedVideos.insert(plan.retainedVideo);
        if (!plan.retainedThumbnail.isEmpty())
            retainedThumbnails.insert(plan.retainedThumbnail);

        newManifestEntries.insert(planned.localPath, storedEntry(planned));
        scanEntries.insert(planned.source, planned);
        ++scanIndex;
        if (advance)
            processNextScanSource();
    }

    void failScannedSource(const QString &message)
    {
        Entry entry;
        entry.source = activeProbeSource;
        entry.localPath = WallpaperManager::localPath(activeProbeSource);
        entry.status = QStringLiteral("invalid");
        entry.error = message;
        scanEntries.insert(entry.source, entry);
        activeProbeSource.clear();
        ++scanIndex;
        processNextScanSource();
    }

    void finishScan()
    {
        // A newer request supersedes this snapshot. Preserve the metadata that
        // was already discovered, but do not publish stale entries or clean
        // files against an obsolete source list and display profile.
        if (pendingRequest) {
            QJsonObject mergedEntries = previousManifestEntries;
            for (auto iterator = newManifestEntries.constBegin(); iterator != newManifestEntries.constEnd(); ++iterator)
                mergedEntries.insert(iterator.key(), iterator.value());
            saveManifest(mergedEntries);
            scanActive = false;
            reconcileTimer.start(0);
            updateBusy();
            return;
        }

        removeUnretained(videoCachePath, {QStringLiteral("*.mp4")}, retainedVideos);
        WallpaperImageCache::removeMatchingFiles(videoCachePath, {QStringLiteral("*.partial.*")});
        const QString thumbnailDirectory = QDir(videoCachePath).filePath(QStringLiteral("thumbnails"));
        removeUnretained(thumbnailDirectory, {QStringLiteral("*.jpg")}, retainedThumbnails);
        WallpaperImageCache::removeMatchingFiles(thumbnailDirectory, {QStringLiteral("*.partial.*")});
        saveManifest(newManifestEntries);

        entries = scanEntries;
        transcodeQueue.clear();
        thumbnailQueue.clear();
        for (const QString &source : scanRequest.sources) {
            const Entry entry = entries.value(source);
            if (entry.status == QStringLiteral("queued"))
                transcodeQueue.append(source);
            if (entry.thumbnailStatus == QStringLiteral("queued"))
                thumbnailQueue.append(source);
        }
        prioritize(transcodeQueue, scanRequest.preferred);
        prioritize(thumbnailQueue, scanRequest.preferred);
        consecutiveThumbnails = 0;

        if (preferredSource != scanRequest.preferred) {
            preferredSource = scanRequest.preferred;
            emit q->preferredSourceChanged();
        }
        scanActive = false;
        bumpRevision();

        const int delay = expedited ? 50 : (startupGracePending ? 2500 : 250);
        startupGracePending = false;
        expedited = false;
        scheduleNext(delay);
        updateBusy();
    }

    static void prioritize(QList<QString> &queue, const QString &preferred)
    {
        std::stable_sort(queue.begin(), queue.end(), [&](const QString &left, const QString &right) {
            return left == preferred && right != preferred;
        });
    }

    static void removeUnretained(const QString &directory,
                                 const QStringList &filters,
                                 const QSet<QString> &retained)
    {
        QDir dir(directory);
        const QFileInfoList files = dir.entryInfoList(filters, QDir::Files | QDir::NoSymLinks);
        for (const QFileInfo &file : files) {
            if (!retained.contains(file.absoluteFilePath()))
                QFile::remove(file.absoluteFilePath());
        }
    }

    void scheduleNext(int delay)
    {
        if (!pendingRequest && transcodeQueue.isEmpty() && thumbnailQueue.isEmpty()) {
            updateBusy();
            return;
        }
        jobTimer.start(std::max(0, delay));
        updateBusy();
    }

    void startNextJob()
    {
        if (pendingRequest) {
            beginScan();
            return;
        }
        if (scanActive || process.state() != QProcess::NotRunning)
            return;

        const bool transcodeAllowed = canTranscode() && !transcodeQueue.isEmpty()
            && power.allowsSource(transcodeQueue.first(), preferredSource);
        const bool preferredTranscode = transcodeAllowed && transcodeQueue.first() == preferredSource;
        const bool preferredThumbnail = !thumbnailQueue.isEmpty()
            && thumbnailQueue.first() == preferredSource;
        const bool thumbnailBurst = !thumbnailQueue.isEmpty()
            && (!transcodeAllowed || consecutiveThumbnails < 4);

        if (preferredThumbnail || (!preferredTranscode && thumbnailBurst)) {
            startThumbnail();
        } else if (transcodeAllowed) {
            startTranscode();
        }
        updateBusy();
    }

    void startTranscode()
    {
        if (transcodeQueue.isEmpty())
            return;
        activeSource = transcodeQueue.takeFirst();
        auto iterator = entries.find(activeSource);
        if (iterator == entries.end() || iterator->status != QStringLiteral("queued")) {
            QTimer::singleShot(0, q, [this] { startNextJob(); });
            return;
        }
        iterator->status = QStringLiteral("converting");
        iterator->progress = 0.0;
        iterator->error.clear();
        bumpRevision();
        consecutiveThumbnails = 0;
        job = Job::Transcode;
        lastProgressUpdate = 0;
        activeTemporaryPath = iterator->playbackPath + QStringLiteral(".partial.%1.mp4")
                                                           .arg(QCoreApplication::applicationPid());
        QFile::remove(activeTemporaryPath);
        hardwareAttempt = hardwareAvailable;
        startTranscodeProcess();
    }

    void startTranscodeProcess()
    {
        const Entry entry = entries.value(activeSource);
        const QString ffmpeg = QStandardPaths::findExecutable(QStringLiteral("ffmpeg"));
        if (ffmpeg.isEmpty()) {
            finishTranscodeFailure(QCoreApplication::translate("WallpaperManager",
                                                               "FFmpeg video support is not installed."));
            return;
        }

        startCommand(ffmpeg,
                     WallpaperProcessCommands::transcodeArguments(entry,
                                                                  hardwareAttempt,
                                                                  hardwareDevice,
                                                                  activeTemporaryPath),
                     !hardwareAttempt);
    }

    void startThumbnail()
    {
        if (thumbnailQueue.isEmpty())
            return;
        activeSource = thumbnailQueue.takeFirst();
        auto iterator = entries.find(activeSource);
        if (iterator == entries.end() || iterator->thumbnailStatus != QStringLiteral("queued")) {
            QTimer::singleShot(0, q, [this] { startNextJob(); });
            return;
        }
        iterator->thumbnailStatus = QStringLiteral("generating");
        bumpRevision();
        ++consecutiveThumbnails;
        job = Job::Thumbnail;
        activeTemporaryPath = QFileInfo(iterator->thumbnailPath)
                                  .dir()
                                  .filePath(QFileInfo(iterator->thumbnailPath).completeBaseName()
                                            + QStringLiteral(".partial.%1.jpg")
                                                  .arg(QCoreApplication::applicationPid()));
        QFile::remove(activeTemporaryPath);
        QDir().mkpath(QFileInfo(activeTemporaryPath).dir().absolutePath());

        const QString input = iterator->status == QStringLiteral("ready")
            && isNonemptyFile(iterator->playbackPath)
            ? iterator->playbackPath
            : iterator->localPath;
        const QString ffmpeg = QStandardPaths::findExecutable(QStringLiteral("ffmpeg"));
        if (ffmpeg.isEmpty()) {
            finishThumbnail(false);
            return;
        }
        startCommand(ffmpeg,
                     WallpaperProcessCommands::thumbnailArguments(input, activeTemporaryPath),
                     true);
    }

    void consumeProcessOutput()
    {
        const QByteArray data = process.readAllStandardOutput();
        if (job != Job::Transcode) {
            standardOutput.append(data);
            return;
        }
        lineBuffer.append(data);
        qsizetype newline = -1;
        while ((newline = lineBuffer.indexOf('\n')) >= 0) {
            const QByteArray line = lineBuffer.left(newline).trimmed();
            lineBuffer.remove(0, newline + 1);
            const qsizetype separator = line.indexOf('=');
            if (separator < 0)
                continue;
            const QByteArray key = line.left(separator);
            if (key != "out_time_us" && key != "out_time_ms")
                continue;
            bool ok = false;
            const double microseconds = line.mid(separator + 1).toDouble(&ok);
            const Entry entry = entries.value(activeSource);
            if (!ok || entry.duration <= 0.0)
                continue;
            const double progress = std::clamp(microseconds / 1'000'000.0 / entry.duration, 0.0, 0.99);
            const qint64 now = QDateTime::currentMSecsSinceEpoch();
            if (lastProgressUpdate != 0 && progress < 0.99 && now - lastProgressUpdate < 150)
                continue;
            lastProgressUpdate = now;
            updateEntry(activeSource, [progress](Entry &value) { value.progress = progress; });
        }
    }

    void finishProcess(int exitCode)
    {
        if (processFinishHandled)
            return;
        processFinishHandled = true;
        jobWatchdog.stop();
        const Job completedJob = job;
        if (completedJob != Job::Transcode)
            standardOutput.append(process.readAllStandardOutput());
        else
            process.readAllStandardOutput();
        standardError.append(process.readAllStandardError());
        job = Job::None;

        if (timedOutJob != Job::None) {
            const Job timedOut = timedOutJob;
            timedOutJob = Job::None;
            handleTimedOutJob(timedOut);
            updateBusy();
            return;
        }

        if (processCancelled) {
            processCancelled = false;
            QFile::remove(activeTemporaryPath);
            clearActiveJob();
            if (pendingRequest)
                reconcileTimer.start(0);
            else
                scheduleNext(50);
            updateBusy();
            return;
        }

        switch (completedJob) {
        case Job::DetectHardware: {
            const bool oldCanTranscode = canTranscode();
            const bool oldHardware = hardwareAvailable;
            hardwareAvailable = exitCode == 0 && standardOutput.contains("h264_vaapi");
            hardwareChecked = true;
            if (oldHardware != hardwareAvailable)
                emit q->hardwareAvailableChanged();
            if (oldCanTranscode != canTranscode())
                emit q->canTranscodeChanged();
            continueScanAfterDetection();
            break;
        }
        case Job::ProbeSource:
            finishProbe(exitCode);
            break;
        case Job::Transcode:
            finishTranscode(exitCode);
            break;
        case Job::Thumbnail:
            finishThumbnail(exitCode == 0 && isNonemptyFile(activeTemporaryPath));
            break;
        case Job::None:
            break;
        }
        updateBusy();
    }

    void handleTimedOutJob(Job timedOut)
    {
        switch (timedOut) {
        case Job::DetectHardware: {
            const bool hadHardware = hardwareAvailable;
            hardwareChecked = true;
            hardwareAvailable = false;
            if (hadHardware) {
                emit q->hardwareAvailableChanged();
                emit q->canTranscodeChanged();
            }
            continueScanAfterDetection();
            break;
        }
        case Job::ProbeSource:
            failScannedSource(QCoreApplication::translate("WallpaperManager",
                                                          "Video inspection timed out."));
            break;
        case Job::Transcode:
            QFile::remove(activeTemporaryPath);
            finishTranscodeFailure(QCoreApplication::translate("WallpaperManager",
                                                               "Video conversion timed out."));
            break;
        case Job::Thumbnail:
            finishThumbnail(false);
            break;
        case Job::None:
            break;
        }
    }

    void finishProbe(int exitCode)
    {
        const QJsonObject root = QJsonDocument::fromJson(standardOutput).object();
        const QJsonArray streams = root.value(QStringLiteral("streams")).toArray();
        const QJsonObject stream = streams.isEmpty() ? QJsonObject() : streams.at(0).toObject();
        const int width = stream.value(QStringLiteral("width")).toInt();
        const int height = stream.value(QStringLiteral("height")).toInt();
        const double duration = root.value(QStringLiteral("format"))
                                    .toObject()
                                    .value(QStringLiteral("duration"))
                                    .toString()
                                    .toDouble();
        const QString frameRate = WallpaperMedia::normalizedFrameRate(stream.value(QStringLiteral("avg_frame_rate")).toString(),
                                                      stream.value(QStringLiteral("r_frame_rate")).toString());
        if (exitCode != 0 || width < 1 || height < 1 || duration <= 0.0 || frameRate.isEmpty()) {
            failScannedSource(QCoreApplication::translate("WallpaperManager",
                                                          "This video format could not be read."));
            return;
        }

        const QString source = activeProbeSource;
        const QFileInfo info(WallpaperManager::localPath(source));
        Entry entry;
        entry.source = source;
        entry.localPath = info.absoluteFilePath();
        entry.sourceSize = info.size();
        entry.sourceModified = modifiedNanoseconds(info.absoluteFilePath());
        entry.sourceWidth = width;
        entry.sourceHeight = height;
        entry.duration = duration;
        entry.sourceFrameRate = frameRate;
        activeProbeSource.clear();
        finishScannedSource(entry, previousManifestEntries.value(entry.localPath).toObject());
    }

    void finishTranscode(int exitCode)
    {
        if (exitCode == 0 && isNonemptyFile(activeTemporaryPath)) {
            Entry &entry = entries[activeSource];
            if (replaceFile(activeTemporaryPath, entry.playbackPath)) {
                entry.status = QStringLiteral("ready");
                entry.progress = 1.0;
                entry.error.clear();
                updateManifestEntry(entry);
                bumpRevision();
                clearActiveJob();
                scheduleNext(50);
                return;
            }
        }

        QFile::remove(activeTemporaryPath);
        if (hardwareAttempt) {
            hardwareAttempt = false;
            job = Job::Transcode;
            startTranscodeProcess();
            return;
        }
        const QString message = standardError.trimmed().isEmpty()
            ? QCoreApplication::translate("WallpaperManager", "The wallpaper video could not be converted.")
            : QCoreApplication::translate("WallpaperManager", "FFmpeg could not convert this wallpaper video.");
        finishTranscodeFailure(message);
    }

    void finishTranscodeFailure(const QString &message)
    {
        updateEntry(activeSource, [&](Entry &entry) {
            entry.status = QStringLiteral("failed");
            entry.progress = 0.0;
            entry.error = message;
        });
        clearActiveJob();
        scheduleNext(50);
    }

    void finishThumbnail(bool success)
    {
        auto iterator = entries.find(activeSource);
        if (iterator != entries.end()) {
            if (success) {
                success = replaceFile(activeTemporaryPath, iterator->thumbnailPath);
            }
            if (!success)
                QFile::remove(activeTemporaryPath);
            iterator->thumbnailStatus = success ? QStringLiteral("ready") : QStringLiteral("failed");
            bumpRevision();
        }
        clearActiveJob();
        scheduleNext(50);
    }

    void clearActiveJob()
    {
        job = Job::None;
        activeSource.clear();
        activeTemporaryPath.clear();
        hardwareAttempt = false;
    }

    void updateManifestEntry(const Entry &entry)
    {
        QJsonObject manifest = loadManifest();
        QJsonObject manifestEntries = manifest.value(QStringLiteral("entries")).toObject();
        manifestEntries.insert(entry.localPath, storedEntry(entry));
        saveManifest(manifestEntries);
    }

    void beginImagePreparation()
    {
        if (imageWatcher.isRunning() || !pendingImage)
            return;
        activeImage = pendingImage;
        pendingImage.reset();
        const ImageRequest request = *activeImage;
        const QString cache = imageCachePath;
        imageWatcher.setFuture(QtConcurrent::run([request, cache] {
            return WallpaperImageCache::prepare(request.localPath, cache, request.width, request.height);
        }));
        updateBusy();
    }

    void finishImagePreparation()
    {
        if (!activeImage)
            return;
        const ImageRequest request = *activeImage;
        activeImage.reset();
        const QVariantMap result = imageWatcher.result();
        const QString playbackPath = result.value(QStringLiteral("playbackPath")).toString();
        QVariantMap entry;
        if (!playbackPath.isEmpty()) {
            entry = result;
            entry.insert(QStringLiteral("status"),
                         result.value(QStringLiteral("generated")).toBool() ? QStringLiteral("ready")
                                                                            : QStringLiteral("original"));
            entry.insert(QStringLiteral("playbackSource"), fileUrl(playbackPath));
            entry.insert(QStringLiteral("error"), QString());
        } else {
            entry.insert(QStringLiteral("status"), QStringLiteral("failed"));
            entry.insert(QStringLiteral("playbackSource"), request.sourceUrl);
            entry.insert(QStringLiteral("error"), result.value(QStringLiteral("error")));
        }
        imageEntries.insert(request.sourceUrl, entry);
        imageEntryOrder.removeAll(request.sourceUrl);
        imageEntryOrder.append(request.sourceUrl);
        while (imageEntryOrder.size() > 32)
            imageEntries.remove(imageEntryOrder.takeFirst());
        bumpRevision();
        if (pendingImage)
            imageTimer.start();
        updateBusy();
    }
};

WallpaperManager::WallpaperManager(QObject *parent)
    : QObject(parent)
    , d(std::make_unique<Private>(this))
{
}

WallpaperManager::~WallpaperManager() = default;

bool WallpaperManager::busy() const
{
    return d->busy();
}

bool WallpaperManager::hardwareAvailable() const
{
    return d->hardwareAvailable;
}

bool WallpaperManager::canTranscode() const
{
    return d->canTranscode();
}

QStringList WallpaperManager::knownSources() const
{
    return d->knownSources;
}

QString WallpaperManager::preferredSource() const
{
    return d->preferredSource;
}

int WallpaperManager::revision() const
{
    return d->revision;
}

void WallpaperManager::configure(const QString &videoCachePath, const QString &imageCachePath)
{
    const QString video = localPath(videoCachePath);
    const QString images = localPath(imageCachePath);
    if (video.isEmpty() || images.isEmpty())
        return;
    d->videoCachePath = QDir::cleanPath(video);
    d->imageCachePath = QDir::cleanPath(images);
    d->manifest.setDirectory(d->videoCachePath);
    QDir().mkpath(d->videoCachePath);
    QDir().mkpath(d->imageCachePath);
}

void WallpaperManager::setPowerState(bool powerSaver, bool onBattery)
{
    const bool oldCanTranscode = d->canTranscode();
    d->power.setPowerState(powerSaver, onBattery);
    if (oldCanTranscode != d->canTranscode())
        emit canTranscodeChanged();
    if (d->canTranscode())
        d->scheduleNext(50);
}

void WallpaperManager::reconcile(const QVariantList &sources,
                                 int width,
                                 int height,
                                 const QString &preferredSource,
                                 bool forceRebuild)
{
    if (d->videoCachePath.isEmpty())
        return;
    const QStringList uniqueSources = WallpaperSources::uniqueVideoSources(sources);

    if (d->knownSources != uniqueSources) {
        d->knownSources = uniqueSources;
        emit knownSourcesChanged();
    }
    d->pendingRequest = Private::Request{uniqueSources,
                                         std::max(2, width),
                                         std::max(2, height),
                                         preferredSource,
                                         forceRebuild};
    const bool profileChanged = d->scanRequest.width != std::max(2, width)
        || d->scanRequest.height != std::max(2, height);
    const bool activeSourceRemoved = !d->activeSource.isEmpty()
        && !uniqueSources.contains(d->activeSource);
    if ((d->job == Private::Job::Transcode || d->job == Private::Job::Thumbnail)
        && d->process.state() != QProcess::NotRunning
        && (profileChanged || activeSourceRemoved)) {
        d->processCancelled = true;
        d->process.kill();
    }
    d->reconcileTimer.start();
    d->updateBusy();
}

void WallpaperManager::rebuild()
{
    if (d->busy() || d->knownSources.isEmpty())
        return;
    for (auto iterator = d->entries.begin(); iterator != d->entries.end(); ++iterator) {
        if (iterator->status == QStringLiteral("original"))
            continue;
        iterator->status = QStringLiteral("checking");
        iterator->progress = 0.0;
        iterator->playbackPath.clear();
        iterator->error.clear();
    }
    d->bumpRevision();
    reconcile(QVariantList(d->knownSources.cbegin(), d->knownSources.cend()),
              d->scanRequest.width,
              d->scanRequest.height,
              d->preferredSource,
              true);
}

void WallpaperManager::expeditePendingWork()
{
    const bool discoveryPending = d->scanActive || d->reconcileTimer.isActive() || d->pendingRequest;
    const bool workPending = d->jobTimer.isActive() || !d->transcodeQueue.isEmpty()
        || !d->thumbnailQueue.isEmpty();
    if (!d->startupGracePending && !discoveryPending && !workPending)
        return;
    d->expedited = true;
    if (d->jobTimer.isActive())
        d->scheduleNext(50);
}

void WallpaperManager::prepareImage(const QString &source, int width, int height)
{
    if (!isImage(source) || !isLocalFile(source) || d->imageCachePath.isEmpty())
        return;
    const Private::ImageRequest request{source,
                                        localPath(source),
                                        std::max(1, width),
                                        std::max(1, height)};
    d->pendingImage = request;
    if (!d->imageEntries.contains(source)) {
        d->imageEntries.insert(source,
                               {{QStringLiteral("status"), QStringLiteral("checking")},
                                {QStringLiteral("playbackSource"), QString()},
                                {QStringLiteral("error"), QString()}});
        d->bumpRevision();
    }
    d->imageTimer.start();
    d->updateBusy();
}

QVariantMap WallpaperManager::entryFor(const QString &source) const
{
    const auto iterator = d->entries.constFind(source);
    return iterator == d->entries.cend() ? QVariantMap() : iterator->toVariant();
}

QString WallpaperManager::imagePlaybackSource(const QString &source) const
{
    return d->imageEntries.value(source).value(QStringLiteral("playbackSource")).toString();
}

bool WallpaperManager::isSelectable(const QString &source) const
{
    if (!isVideo(source))
        return true;
    const auto iterator = d->entries.constFind(source);
    return iterator != d->entries.cend()
        && (iterator->status == QStringLiteral("ready") || iterator->status == QStringLiteral("original"));
}

QString WallpaperManager::playbackSource(const QString &source) const
{
    const auto iterator = d->entries.constFind(source);
    if (iterator == d->entries.cend() || !isSelectable(source))
        return {};
    return fileUrl(iterator->playbackPath);
}

QString WallpaperManager::localPath(const QString &source)
{
    return WallpaperSources::localPath(source);
}

bool WallpaperManager::isVideo(const QString &source)
{
    return WallpaperSources::isVideo(source);
}

bool WallpaperManager::isImage(const QString &source)
{
    return WallpaperSources::isImage(source);
}

bool WallpaperManager::isLocalFile(const QString &source)
{
    const QUrl url(source);
    return url.isLocalFile() || QDir::isAbsolutePath(source);
}
