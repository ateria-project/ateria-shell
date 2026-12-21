#include "lockguardstate.h"

#include <QCommandLineOption>
#include <QCommandLineParser>
#include <QCoreApplication>
#include <QDateTime>
#include <QFile>
#include <QFileInfo>
#include <QProcess>
#include <QStandardPaths>
#include <QStringList>
#include <QTextStream>
#include <QThread>
#include <QTimer>

#include <csignal>
#include <unistd.h>

namespace {

QString g_logPath;

void logLine(const QString &message)
{
    const QString line = QDateTime::currentDateTime().toString(Qt::ISODate)
        + QStringLiteral(" ateria-lock-guard: ") + message;

    if (g_logPath.isEmpty()) {
        QTextStream(stderr) << line << '\n';
        return;
    }

    QFile file(g_logPath);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Append | QIODevice::Text))
        return;

    QTextStream stream(&file);
    stream << line << '\n';
}

bool processAlive(qint64 pid)
{
    if (pid <= 0)
        return false;

    if (::kill(static_cast<pid_t>(pid), 0) != 0)
        return false;

    QFile stat(QStringLiteral("/proc/%1/stat").arg(pid));
    if (!stat.open(QIODevice::ReadOnly))
        return true;

    const QByteArray data = stat.readAll();
    const qsizetype close = data.lastIndexOf(')');
    if (close < 0 || close + 2 >= data.size())
        return true;

    // The first field after the command name is the process state. Zombies are
    // dead for our purposes but still answer kill(pid, 0).
    return data.at(close + 2) != 'Z';
}

bool waitForProcessExit(qint64 pid, int timeoutMs)
{
    const int step = 50;
    for (int elapsed = 0; elapsed < timeoutMs; elapsed += step) {
        if (!processAlive(pid))
            return true;
        QThread::msleep(step);
    }
    return !processAlive(pid);
}

QString resolveLocker(const QString &command)
{
    const QString trimmed = command.trimmed();
    if (trimmed.isEmpty())
        return {};

    const QFileInfo info(trimmed);
    if (info.isAbsolute()) {
        return info.isExecutable() ? info.absoluteFilePath() : QString();
    }

    return QStandardPaths::findExecutable(trimmed);
}

bool runLocker(const QString &locker)
{
    for (int attempt = 1; attempt <= 3; ++attempt) {
        logLine(QStringLiteral("starting fallback locker %1 (attempt %2)")
                    .arg(locker)
                    .arg(attempt));

        QProcess process;
        process.setProgram(locker);
        process.setProcessChannelMode(QProcess::MergedChannels);
        process.start();

        if (!process.waitForStarted(5000)) {
            logLine(QStringLiteral("fallback locker did not start: %1").arg(process.errorString()));
            QThread::msleep(500);
            continue;
        }

        // Most lockers run until the user unlocks. If one dies immediately it
        // probably could not acquire the compositor lock; retry briefly.
        if (!process.waitForFinished(1500)) {
            process.waitForFinished(-1);
            const int exitCode = process.exitCode();
            if (exitCode == 0) {
                logLine(QStringLiteral("fallback locker exited normally"));
            } else {
                logLine(QStringLiteral("fallback locker exited with code %1").arg(exitCode));
            }
            return exitCode == 0;
        }

        const QString output = QString::fromUtf8(process.readAll()).trimmed();
        logLine(QStringLiteral("fallback locker exited early with code %1%2")
                    .arg(process.exitCode())
                    .arg(output.isEmpty() ? QString() : QStringLiteral(": ") + output));
        if (process.exitCode() == 0)
            return true;
        QThread::msleep(500);
    }

    return false;
}

} // namespace

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);

    QCommandLineParser parser;
    parser.setApplicationDescription(
        QStringLiteral("Fallback watchdog for the Ateria session lock"));
    parser.addHelpOption();

    const QCommandLineOption logOption(QStringLiteral("log"),
                                       QStringLiteral("Log file."),
                                       QStringLiteral("path"));
    const QCommandLineOption pidOption(QStringLiteral("pid"),
                                       QStringLiteral("Shell process id."),
                                       QStringLiteral("pid"));
    const QCommandLineOption tokenOption(QStringLiteral("token"),
                                         QStringLiteral("Lock session token."),
                                         QStringLiteral("token"));
    const QCommandLineOption timeoutOption(QStringLiteral("timeout"),
                                           QStringLiteral("Heartbeat timeout in milliseconds."),
                                           QStringLiteral("ms"));
    const QCommandLineOption lockerOption(QStringLiteral("locker"),
                                          QStringLiteral("Fallback locker command."),
                                          QStringLiteral("command"));

    parser.addOptions({logOption, pidOption, tokenOption, timeoutOption, lockerOption});
    parser.process(app);

    g_logPath = parser.value(logOption);

    bool pidOk = false;
    const qint64 shellPid = parser.value(pidOption).toLongLong(&pidOk);
    const QString token = parser.value(tokenOption);
    bool timeoutOk = false;
    const int requestedTimeout = parser.value(timeoutOption).toInt(&timeoutOk);
    const int timeoutMs = qBound(3000, timeoutOk ? requestedTimeout : 15000, 120000);
    const QString locker = resolveLocker(parser.value(lockerOption));

    if (!pidOk || shellPid <= 0 || token.isEmpty()) {
        logLine(QStringLiteral("invalid guardian arguments"));
        return 1;
    }

    if (locker.isEmpty())
        logLine(QStringLiteral("no external locker is available; the session will stay locked if the shell fails"));

    logLine(QStringLiteral("watching shell pid %1 with a %2 ms heartbeat timeout")
                .arg(shellPid)
                .arg(timeoutMs));

    int staleTicks = 0;
    qint64 lastKnownHeartbeatMs = -1;
    auto *timer = new QTimer(&app);
    timer->setInterval(1000);

    QObject::connect(timer, &QTimer::timeout, &app, [&]() {
        const LockGuardState::State state = LockGuardState::readState();
        if (!state.locked || state.token != token) {
            logLine(QStringLiteral("lock session ended; guardian exiting"));
            QCoreApplication::exit(0);
            return;
        }

        const bool alive = processAlive(shellPid);
        const qint64 now = LockGuardState::monotonicNowMs();
        const qint64 heartbeat = LockGuardState::readHeartbeatMs();
        if (heartbeat >= 0) {
            if (lastKnownHeartbeatMs < 0 || heartbeat > lastKnownHeartbeatMs)
                lastKnownHeartbeatMs = heartbeat;
        } else if (lastKnownHeartbeatMs < 0) {
            // A missing heartbeat gets the full timeout from the first check
            // instead of being treated as infinitely stale.
            lastKnownHeartbeatMs = now;
        }
        const qint64 age = lastKnownHeartbeatMs < 0
            ? state.timeoutMs + 1
            : qMax<qint64>(0, now - lastKnownHeartbeatMs);
        if (alive && age <= state.timeoutMs) {
            staleTicks = 0;
            return;
        }

        if (alive && age > state.timeoutMs) {
            ++staleTicks;
            if (staleTicks < 2) {
                logLine(QStringLiteral("heartbeat is %1 ms old; waiting one more check")
                            .arg(age));
                return;
            }
        }

        logLine(alive
                    ? QStringLiteral("shell stopped responding; taking over the session lock")
                    : QStringLiteral("shell process exited; taking over the session lock"));

        if (alive) {
            logLine(QStringLiteral("terminating the unresponsive shell"));
            ::kill(static_cast<pid_t>(shellPid), SIGTERM);
            if (!waitForProcessExit(shellPid, 2000)) {
                ::kill(static_cast<pid_t>(shellPid), SIGKILL);
                waitForProcessExit(shellPid, 2000);
            }
        }

        if (locker.isEmpty()) {
            logLine(QStringLiteral("no external locker installed; leaving the session locked"));
            QCoreApplication::exit(2);
            return;
        }

        // Give the compositor a moment to release the old ext-session-lock
        // client before the fallback locker tries to acquire it.
        QThread::msleep(500);

        const bool success = runLocker(locker);
        QCoreApplication::exit(success ? 0 : 3);
    });

    timer->setTimerType(Qt::CoarseTimer);
    timer->start();

    return app.exec();
}
