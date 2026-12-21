#include "sessionmonitor.h"

#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusObjectPath>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusServiceWatcher>
#include <QDBusVariant>
#include <QLoggingCategory>
#include <QStandardPaths>

#include <pwd.h>
#include <unistd.h>

Q_LOGGING_CATEGORY(logSessionMonitor, "ateria.session", QtWarningMsg)

namespace {

constexpr auto login1Service = "org.freedesktop.login1";
constexpr auto login1ManagerPath = "/org/freedesktop/login1";
constexpr auto login1ManagerInterface = "org.freedesktop.login1.Manager";
constexpr auto login1SessionInterface = "org.freedesktop.login1.Session";
constexpr auto dbusPropertiesInterface = "org.freedesktop.DBus.Properties";

} // namespace

SessionMonitor::SessionMonitor(QObject *parent)
    : QObject(parent)
{
    if (const passwd *entry = getpwuid(getuid()); entry != nullptr && entry->pw_name != nullptr)
        m_userName = QString::fromLocal8Bit(entry->pw_name);
    if (m_userName.isEmpty())
        m_userName = qEnvironmentVariable("USER");

    initialize();
}

SessionMonitor::~SessionMonitor()
{
    disconnectSessionSignals();
    disconnectManagerSignals();
}

bool SessionMonitor::available() const
{
    return m_available;
}

bool SessionMonitor::lockedHint() const
{
    return m_lockedHint;
}

bool SessionMonitor::sleeping() const
{
    return m_sleeping;
}

QString SessionMonitor::userName() const
{
    return m_userName;
}

QString SessionMonitor::lastError() const
{
    return m_lastError;
}

bool SessionMonitor::initialize()
{
    if (m_available || m_resolving)
        return m_available;

    QDBusConnection bus = QDBusConnection::systemBus();
    if (!bus.isConnected()) {
        setError(QStringLiteral("The system D-Bus is unavailable."));
        setAvailable(false);
        return false;
    }

    if (m_watcher == nullptr) {
        m_watcher = new QDBusServiceWatcher(QString::fromLatin1(login1Service),
                                            bus,
                                            QDBusServiceWatcher::WatchForRegistration
                                                | QDBusServiceWatcher::WatchForUnregistration,
                                            this);
        connect(m_watcher, &QDBusServiceWatcher::serviceRegistered, this, [this] {
            if (!m_available)
                initialize();
        });
        connect(m_watcher, &QDBusServiceWatcher::serviceUnregistered, this, [this] {
            ++m_resolveGeneration;
            m_resolving = false;
            disconnectSessionSignals();
            m_sessionPath.clear();
            setAvailable(false);
            setError(QStringLiteral("systemd-logind disconnected."));
        });
    }

    if (!m_managerConnected) {
        m_managerConnected = bus.connect(QString::fromLatin1(login1Service),
                                         QString::fromLatin1(login1ManagerPath),
                                         QString::fromLatin1(login1ManagerInterface),
                                         QStringLiteral("PrepareForSleep"),
                                         this,
                                         SLOT(handlePrepareForSleep(bool)));
        if (!m_managerConnected) {
            setError(QStringLiteral("Could not subscribe to logind sleep signals."));
            setAvailable(false);
            return false;
        }
    }

    resolveSession();
    return true;
}

bool SessionMonitor::setLockedHint(bool locked)
{
    if (m_sessionPath.isEmpty())
        return false;

    QDBusMessage message = QDBusMessage::createMethodCall(
        QString::fromLatin1(login1Service),
        m_sessionPath,
        QString::fromLatin1(dbusPropertiesInterface),
        QStringLiteral("Set"));
    message << QString::fromLatin1(login1SessionInterface)
            << QStringLiteral("LockedHint")
            << QVariant::fromValue(QDBusVariant(locked));

    auto *watcher = new QDBusPendingCallWatcher(
        QDBusConnection::systemBus().asyncCall(message), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this,
            [this, locked](QDBusPendingCallWatcher *call) {
                call->deleteLater();
                const QDBusPendingReply<> reply = *call;
                if (reply.isError()) {
                    setError(QStringLiteral("Could not update LockedHint: ")
                             + reply.error().message());
                    return;
                }
                setLockedHintValue(locked);
            });
    return true;
}

QString SessionMonitor::findExecutable(const QString &name) const
{
    const QString trimmed = name.trimmed();
    if (trimmed.isEmpty())
        return {};

    return QStandardPaths::findExecutable(trimmed);
}

void SessionMonitor::resolveSession()
{
    if (m_resolving)
        return;

    m_resolving = true;
    const quint64 generation = ++m_resolveGeneration;
    disconnectSessionSignals();
    m_sessionPath.clear();

    const QString sessionId = qEnvironmentVariable("XDG_SESSION_ID").trimmed();
    QDBusMessage message;
    if (!sessionId.isEmpty()) {
        message = QDBusMessage::createMethodCall(
            QString::fromLatin1(login1Service),
            QString::fromLatin1(login1ManagerPath),
            QString::fromLatin1(login1ManagerInterface),
            QStringLiteral("GetSession"));
        message << sessionId;
    } else {
        message = QDBusMessage::createMethodCall(
            QString::fromLatin1(login1Service),
            QString::fromLatin1(login1ManagerPath),
            QString::fromLatin1(login1ManagerInterface),
            QStringLiteral("GetSessionByPID"));
        message << static_cast<quint32>(QCoreApplication::applicationPid());
    }

    auto *watcher = new QDBusPendingCallWatcher(
        QDBusConnection::systemBus().asyncCall(message), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this,
            [this, generation](QDBusPendingCallWatcher *call) {
                call->deleteLater();
                if (generation != m_resolveGeneration)
                    return;
                m_resolving = false;

                const QDBusPendingReply<QDBusObjectPath> reply = *call;
                if (reply.isError()) {
                    setError(QStringLiteral("Could not resolve the logind session: ")
                             + reply.error().message());
                    setAvailable(false);
                    return;
                }

                m_sessionPath = reply.value().path();
                if (m_sessionPath.isEmpty()) {
                    setError(QStringLiteral("logind returned an empty session path."));
                    setAvailable(false);
                    return;
                }

                if (!connectSessionSignals()) {
                    setError(QStringLiteral("Could not subscribe to logind session signals."));
                    setAvailable(false);
                    return;
                }

                setError(QString());
                setAvailable(true);
                readLockedHint();
            });
}

bool SessionMonitor::connectSessionSignals()
{
    QDBusConnection bus = QDBusConnection::systemBus();
    const bool lockConnected = bus.connect(QString::fromLatin1(login1Service),
                                           m_sessionPath,
                                           QString::fromLatin1(login1SessionInterface),
                                           QStringLiteral("Lock"),
                                           this,
                                           SLOT(handleLock()));
    const bool unlockConnected = bus.connect(QString::fromLatin1(login1Service),
                                             m_sessionPath,
                                             QString::fromLatin1(login1SessionInterface),
                                             QStringLiteral("Unlock"),
                                             this,
                                             SLOT(handleUnlock()));
    const bool propertiesConnected = bus.connect(QString::fromLatin1(login1Service),
                                                 m_sessionPath,
                                                 QString::fromLatin1(dbusPropertiesInterface),
                                                 QStringLiteral("PropertiesChanged"),
                                                 this,
                                                 SLOT(handlePropertiesChanged(QString,
                                                                              QVariantMap,
                                                                              QStringList)));
    return lockConnected && unlockConnected && propertiesConnected;
}

void SessionMonitor::disconnectSessionSignals()
{
    QDBusConnection bus = QDBusConnection::systemBus();
    if (m_sessionPath.isEmpty())
        return;

    bus.disconnect(QString::fromLatin1(login1Service),
                   m_sessionPath,
                   QString::fromLatin1(login1SessionInterface),
                   QStringLiteral("Lock"),
                   this,
                   SLOT(handleLock()));
    bus.disconnect(QString::fromLatin1(login1Service),
                   m_sessionPath,
                   QString::fromLatin1(login1SessionInterface),
                   QStringLiteral("Unlock"),
                   this,
                   SLOT(handleUnlock()));
    bus.disconnect(QString::fromLatin1(login1Service),
                   m_sessionPath,
                   QString::fromLatin1(dbusPropertiesInterface),
                   QStringLiteral("PropertiesChanged"),
                   this,
                   SLOT(handlePropertiesChanged(QString, QVariantMap, QStringList)));
}

void SessionMonitor::disconnectManagerSignals()
{
    if (!m_managerConnected)
        return;

    QDBusConnection::systemBus().disconnect(QString::fromLatin1(login1Service),
                                            QString::fromLatin1(login1ManagerPath),
                                            QString::fromLatin1(login1ManagerInterface),
                                            QStringLiteral("PrepareForSleep"),
                                            this,
                                            SLOT(handlePrepareForSleep(bool)));
    m_managerConnected = false;
}

void SessionMonitor::readLockedHint()
{
    if (m_sessionPath.isEmpty())
        return;

    QDBusMessage message = QDBusMessage::createMethodCall(
        QString::fromLatin1(login1Service),
        m_sessionPath,
        QString::fromLatin1(dbusPropertiesInterface),
        QStringLiteral("Get"));
    message << QString::fromLatin1(login1SessionInterface) << QStringLiteral("LockedHint");

    auto *watcher = new QDBusPendingCallWatcher(
        QDBusConnection::systemBus().asyncCall(message), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this,
            [this](QDBusPendingCallWatcher *call) {
                call->deleteLater();
                const QDBusPendingReply<QDBusVariant> reply = *call;
                if (reply.isError()) {
                    setError(QStringLiteral("Could not read LockedHint: ")
                             + reply.error().message());
                    return;
                }
                setLockedHintValue(reply.value().variant().toBool());
            });
}

void SessionMonitor::handleLock()
{
    emit lockRequested();
}

void SessionMonitor::handleUnlock()
{
    setLockedHintValue(false);
}

void SessionMonitor::handlePrepareForSleep(bool sleeping)
{
    setSleeping(sleeping);
    emit prepareForSleep(sleeping);
}

void SessionMonitor::handlePropertiesChanged(const QString &interfaceName,
                                             const QVariantMap &changedProperties,
                                             const QStringList &invalidatedProperties)
{
    if (interfaceName != QLatin1String(login1SessionInterface))
        return;

    const auto locked = changedProperties.constFind(QStringLiteral("LockedHint"));
    if (locked != changedProperties.constEnd()) {
        setLockedHintValue(locked->toBool());
        return;
    }

    if (invalidatedProperties.contains(QStringLiteral("LockedHint")))
        readLockedHint();
}

void SessionMonitor::setAvailable(bool available)
{
    if (m_available == available)
        return;

    m_available = available;
    emit availableChanged();
}

void SessionMonitor::setLockedHintValue(bool locked)
{
    if (m_lockedHint == locked)
        return;

    m_lockedHint = locked;
    emit lockedHintChanged();
}

void SessionMonitor::setSleeping(bool sleeping)
{
    if (m_sleeping == sleeping)
        return;

    m_sleeping = sleeping;
    emit sleepingChanged();
}

void SessionMonitor::setError(const QString &message)
{
    if (m_lastError == message)
        return;

    m_lastError = message;
    if (!message.isEmpty())
        qCWarning(logSessionMonitor).noquote() << message;

    emit lastErrorChanged();
}
