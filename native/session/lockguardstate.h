#pragma once

#include <QByteArray>
#include <QDir>
#include <QFile>
#include <QFileDevice>
#include <QFileInfo>
#include <QSaveFile>
#include <QStandardPaths>
#include <QString>

#include <ctime>
#include <limits>

/*
 * Shared state protocol between Ateria.Session.LockGuardian and the detached
 * ateria-lock-guard helper.
 *
 * The shell owns a small state file in the user runtime directory while the
 * session is locked. The helper only takes over when that state still says
 * "locked", the shell process is gone, or its heartbeat has gone stale.
 */
namespace LockGuardState {

struct State {
    QString token;
    qint64 pid = 0;
    bool locked = false;
    QString locker;
    int timeoutMs = 15000;
};

inline QString runtimeDirectory()
{
    QString directory = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation);
    if (directory.isEmpty())
        directory = QDir::tempPath();
    return directory + QStringLiteral("/ateria");
}

inline QString statePath()
{
    return runtimeDirectory() + QStringLiteral("/lock-guard.state");
}

inline QString heartbeatPath()
{
    return runtimeDirectory() + QStringLiteral("/lock-guard.heartbeat");
}

inline QString logPath()
{
    return runtimeDirectory() + QStringLiteral("/lock-guard.log");
}

inline bool ensureDirectory()
{
    const QString directory = runtimeDirectory();
    if (QFileInfo::exists(directory))
        return true;
    return QDir().mkpath(directory);
}

inline bool writeState(const State &state)
{
    if (!ensureDirectory())
        return false;

    QSaveFile file(statePath());
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return false;

    QByteArray data;
    data += "version=1\n";
    data += "token=" + state.token.toUtf8() + '\n';
    data += "pid=" + QByteArray::number(state.pid) + '\n';
    data += "locked=" + QByteArray(state.locked ? "1" : "0") + '\n';
    data += "locker=" + state.locker.toUtf8() + '\n';
    data += "timeout=" + QByteArray::number(state.timeoutMs) + '\n';

    if (file.write(data) != data.size()) {
        file.cancelWriting();
        return false;
    }
    if (!file.commit())
        return false;

    QFile::setPermissions(statePath(),
                          QFileDevice::ReadOwner | QFileDevice::WriteOwner);
    return true;
}

inline State readState()
{
    State state;

    QFile file(statePath());
    if (!file.open(QIODevice::ReadOnly))
        return state;

    const QByteArray data = file.readAll();
    const auto lines = data.split('\n');
    for (const QByteArray &line : lines) {
        const qsizetype separator = line.indexOf('=');
        if (separator <= 0)
            continue;

        const QByteArray key = line.left(separator);
        const QByteArray value = line.mid(separator + 1);

        if (key == "token") {
            state.token = QString::fromUtf8(value);
        } else if (key == "pid") {
            bool ok = false;
            state.pid = value.toLongLong(&ok);
            if (!ok)
                state.pid = 0;
        } else if (key == "locked") {
            state.locked = value == "1";
        } else if (key == "locker") {
            state.locker = QString::fromUtf8(value);
        } else if (key == "timeout") {
            bool ok = false;
            const int timeout = value.toInt(&ok);
            if (ok && timeout > 0)
                state.timeoutMs = timeout;
        }
    }

    return state;
}

inline bool touchHeartbeat()
{
    if (!ensureDirectory())
        return false;

    // CLOCK_MONOTONIC does not advance while the machine is suspended, so a
    // suspend/resume cycle is not mistaken for an unresponsive shell.
    timespec now{};
    clock_gettime(CLOCK_MONOTONIC, &now);
    const qint64 milliseconds = static_cast<qint64>(now.tv_sec) * 1000
        + static_cast<qint64>(now.tv_nsec) / 1000000;

    // Replace the heartbeat atomically. Writing it in place truncates the
    // file before the new timestamp is stored, so the guardian can observe an
    // empty file and mistake a healthy shell for a frozen one.
    QSaveFile file(heartbeatPath());
    if (!file.open(QIODevice::WriteOnly))
        return false;
    const QByteArray data = QByteArray::number(milliseconds);
    if (file.write(data) != data.size()) {
        file.cancelWriting();
        return false;
    }
    if (!file.commit())
        return false;

    QFile::setPermissions(heartbeatPath(),
                          QFileDevice::ReadOwner | QFileDevice::WriteOwner);
    return true;
}

// Returns the raw monotonic timestamp, or -1 when the heartbeat cannot be
// read or parsed. A timestamp of 0 is kept as-is so stale sentinels are still
// recognised as stale.
inline qint64 readHeartbeatMs()
{
    QFile file(heartbeatPath());
    if (!file.open(QIODevice::ReadOnly))
        return -1;

    bool ok = false;
    const qint64 timestamp = file.readAll().trimmed().toLongLong(&ok);
    if (!ok || timestamp < 0)
        return -1;
    return timestamp;
}

inline qint64 monotonicNowMs()
{
    timespec now{};
    clock_gettime(CLOCK_MONOTONIC, &now);
    return static_cast<qint64>(now.tv_sec) * 1000
        + static_cast<qint64>(now.tv_nsec) / 1000000;
}

inline qint64 heartbeatAgeMs()
{
    const qint64 timestamp = readHeartbeatMs();
    if (timestamp < 0)
        return std::numeric_limits<qint64>::max();

    return monotonicNowMs() - timestamp;
}

} // namespace LockGuardState
