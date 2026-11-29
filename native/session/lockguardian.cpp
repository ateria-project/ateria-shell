#include "lockguardian.h"

#include "lockguardstate.h"

#include <QCoreApplication>
#include <QFile>
#include <QFileInfo>
#include <QLoggingCategory>
#include <QProcess>
#include <QStandardPaths>
#include <QUuid>

#ifdef Q_OS_LINUX
#include <dlfcn.h>
#endif

Q_LOGGING_CATEGORY(logLockGuardian, "ateria.session.lockguardian", QtWarningMsg)

namespace {

// A stable symbol inside the shared module. dladdr() on it gives the directory
// containing libateria_session.so, where the helper is built and installed.
extern "C" Q_DECL_EXPORT void ateriaLockGuardianAnchor()
{
}

QString helperPath()
{
    const QString override = qEnvironmentVariable("ATERIA_LOCK_GUARD");
    if (!override.isEmpty() && QFileInfo(override).isExecutable())
        return override;

#ifdef Q_OS_LINUX
    Dl_info info{};
    if (dladdr(reinterpret_cast<void *>(&ateriaLockGuardianAnchor), &info) != 0
        && info.dli_fname != nullptr) {
        const QFileInfo library(QString::fromLocal8Bit(info.dli_fname));
        const QString candidate = library.absolutePath() + QStringLiteral("/ateria-lock-guard");
        if (QFileInfo(candidate).isExecutable())
            return candidate;
    }
#endif

    return QStandardPaths::findExecutable(QStringLiteral("ateria-lock-guard"));
}

} // namespace

LockGuardian::LockGuardian(QObject *parent)
    : QObject(parent)
{
    m_heartbeat.setInterval(1000);
    m_heartbeat.setTimerType(Qt::CoarseTimer);
    connect(&m_heartbeat, &QTimer::timeout, this, &LockGuardian::updateHeartbeat);
}

LockGuardian::~LockGuardian() = default;

bool LockGuardian::active() const
{
    return m_active;
}

QString LockGuardian::lastError() const
{
    return m_lastError;
}

void LockGuardian::prepare()
{
    m_heartbeat.stop();
    m_active = false;

    LockGuardState::State state;
    state.token = QUuid::createUuid().toString(QUuid::WithoutBraces);
    state.pid = QCoreApplication::applicationPid();
    state.locked = false;
    state.timeoutMs = m_timeoutMs;
    m_token = state.token;

    if (!LockGuardState::writeState(state))
        setLastError(QStringLiteral("Could not write the lock guardian state file."));
    else
        setLastError(QString());

    QFile::remove(LockGuardState::heartbeatPath());
}

bool LockGuardian::begin(const QString &lockerCommand, int timeoutMs)
{
    if (m_active)
        return true;

    // A fresh token makes any helper left over from an earlier lock attempt
    // exit instead of racing the new one.
    m_token = QUuid::createUuid().toString(QUuid::WithoutBraces);
    m_locker = lockerCommand.trimmed();
    m_timeoutMs = qBound(3000, timeoutMs, 120000);

    const QString helper = helperPath();
    if (helper.isEmpty()) {
        setLastError(QStringLiteral("The lock guardian helper is not installed."));
        return false;
    }

    LockGuardState::State state;
    state.token = m_token;
    state.pid = QCoreApplication::applicationPid();
    state.locked = true;
    state.locker = m_locker;
    state.timeoutMs = m_timeoutMs;

    if (!LockGuardState::writeState(state) || !LockGuardState::touchHeartbeat()) {
        setLastError(QStringLiteral("Could not start the lock guardian state."));
        state.locked = false;
        LockGuardState::writeState(state);
        return false;
    }

    const QStringList arguments{
        QStringLiteral("--log"),
        LockGuardState::logPath(),
        QStringLiteral("--pid"),
        QString::number(state.pid),
        QStringLiteral("--token"),
        state.token,
        QStringLiteral("--timeout"),
        QString::number(m_timeoutMs),
        QStringLiteral("--locker"),
        m_locker,
    };

    qint64 pid = 0;
    if (!QProcess::startDetached(helper, arguments, QString(), &pid)) {
        setLastError(QStringLiteral("Could not start the lock guardian helper."));
        state.locked = false;
        LockGuardState::writeState(state);
        return false;
    }

    setLastError(QString());
    m_active = true;
    m_heartbeat.start();
    emit activeChanged();

    qCInfo(logLockGuardian) << "started lock guardian" << pid
                            << "with fallback locker" << m_locker;
    return true;
}

void LockGuardian::stop()
{
    if (!m_active && m_heartbeat.isActive())
        m_heartbeat.stop();

    if (m_token.isEmpty())
        return;

    LockGuardState::State state;
    state.token = m_token;
    state.pid = QCoreApplication::applicationPid();
    state.locked = false;
    state.locker = m_locker;
    state.timeoutMs = m_timeoutMs;
    LockGuardState::writeState(state);
    QFile::remove(LockGuardState::heartbeatPath());

    if (!m_active)
        return;

    m_heartbeat.stop();
    m_active = false;
    emit activeChanged();
}

void LockGuardian::updateHeartbeat()
{
    if (m_active && !LockGuardState::touchHeartbeat())
        setLastError(QStringLiteral("Could not update the lock guardian heartbeat."));
}

void LockGuardian::setLastError(const QString &message)
{
    if (m_lastError == message)
        return;

    m_lastError = message;
    if (!message.isEmpty())
        qCWarning(logLockGuardian).noquote() << message;
    emit lastErrorChanged();
}
