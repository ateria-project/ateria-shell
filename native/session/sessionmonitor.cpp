#include "sessionmonitor.h"

#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusObjectPath>
#include <QLoggingCategory>
#include <QStandardPaths>

Q_LOGGING_CATEGORY(logSessionMonitor, "ateria.session", QtWarningMsg)

namespace {

constexpr auto login1Service = "org.freedesktop.login1";
constexpr auto login1ManagerPath = "/org/freedesktop/login1";
constexpr auto login1ManagerInterface = "org.freedesktop.login1.Manager";
constexpr auto login1SessionInterface = "org.freedesktop.login1.Session";
constexpr auto dbusPropertiesInterface = "org.freedesktop.DBus.Properties";

QString replyError(const QDBusMessage &reply)
{
    return reply.errorMessage().isEmpty() ? QStringLiteral("Unknown D-Bus error.")
                                          : reply.errorMessage();
}

} // namespace

SessionMonitor::SessionMonitor(QObject *parent)
    : QObject(parent)
{
    initialize();
}

SessionMonitor::~SessionMonitor()
{
    disconnectSessionSignals();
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

QString SessionMonitor::lastError() const
{
    return m_lastError;
}

bool SessionMonitor::initialize()
{
    if (m_available)
        return true;

    if (!QDBusConnection::systemBus().isConnected()) {
        setError(QStringLiteral("The system D-Bus is unavailable."));
        setAvailable(false);
        return false;
    }

    if (m_manager == nullptr) {
        m_manager = new QDBusInterface(QString::fromLatin1(login1Service),
                                       QString::fromLatin1(login1ManagerPath),
                                       QString::fromLatin1(login1ManagerInterface),
                                       QDBusConnection::systemBus(),
                                       this);
    }

    if (!m_manager->isValid()) {
        setError(QStringLiteral("systemd-logind is unavailable: ")
                 + m_manager->lastError().message());
        setAvailable(false);
        return false;
    }

    if (!resolveSession()) {
        setAvailable(false);
        return false;
    }

    setError(QString());
    setAvailable(true);
    return true;
}

bool SessionMonitor::setLockedHint(bool locked)
{
    if (m_session == nullptr || !m_session->isValid())
        return false;

    const QDBusMessage reply = m_session->call(QStringLiteral("SetLockedHint"), locked);
    if (reply.type() == QDBusMessage::ErrorMessage) {
        setError(QStringLiteral("Could not update LockedHint: ") + replyError(reply));
        return false;
    }

    setLockedHintValue(locked);
    return true;
}

QString SessionMonitor::findExecutable(const QString &name) const
{
    const QString trimmed = name.trimmed();
    if (trimmed.isEmpty())
        return {};

    return QStandardPaths::findExecutable(trimmed);
}

bool SessionMonitor::resolveSession()
{
    disconnectSessionSignals();

    QString sessionId = qEnvironmentVariable("XDG_SESSION_ID").trimmed();

    QDBusMessage reply;
    if (!sessionId.isEmpty()) {
        reply = m_manager->call(QStringLiteral("GetSession"), sessionId);
    } else {
        reply = m_manager->call(QStringLiteral("GetSessionByPID"),
                                static_cast<quint32>(QCoreApplication::applicationPid()));
    }

    if (reply.type() == QDBusMessage::ErrorMessage) {
        setError(QStringLiteral("Could not resolve the logind session: ") + replyError(reply));
        return false;
    }
    if (reply.arguments().isEmpty()
        || !reply.arguments().constFirst().canConvert<QDBusObjectPath>()) {
        setError(QStringLiteral("logind returned an invalid session path."));
        return false;
    }

    m_sessionPath = reply.arguments().constFirst().value<QDBusObjectPath>().path();
    if (m_sessionPath.isEmpty()) {
        setError(QStringLiteral("logind returned an empty session path."));
        return false;
    }

    if (m_session != nullptr) {
        m_session->deleteLater();
        m_session = nullptr;
    }

    m_session = new QDBusInterface(QString::fromLatin1(login1Service),
                                   m_sessionPath,
                                   QString::fromLatin1(login1SessionInterface),
                                   QDBusConnection::systemBus(),
                                   this);
    if (!m_session->isValid()) {
        setError(QStringLiteral("Could not open the logind session: ")
                 + m_session->lastError().message());
        return false;
    }

    setLockedHintValue(m_session->property("LockedHint").toBool());

    QDBusConnection bus = QDBusConnection::systemBus();
    const bool managerConnected = bus.connect(QString::fromLatin1(login1Service),
                                              QString::fromLatin1(login1ManagerPath),
                                              QString::fromLatin1(login1ManagerInterface),
                                              QStringLiteral("PrepareForSleep"),
                                              this,
                                              SLOT(handlePrepareForSleep(bool)));
    const bool lockConnected = bus.connect(QString::fromLatin1(login1Service),
                                           m_sessionPath,
                                           QString::fromLatin1(login1SessionInterface),
                                           QStringLiteral("Lock"),
                                           this,
                                           SLOT(handleLock()));
    const bool propertiesConnected = bus.connect(QString::fromLatin1(login1Service),
                                                 m_sessionPath,
                                                 QString::fromLatin1(dbusPropertiesInterface),
                                                 QStringLiteral("PropertiesChanged"),
                                                 this,
                                                 SLOT(handlePropertiesChanged(QString, QVariantMap, QStringList)));

    if (!managerConnected || !lockConnected || !propertiesConnected) {
        setError(QStringLiteral("Could not subscribe to logind session signals."));
        disconnectSessionSignals();
        return false;
    }

    return true;
}

void SessionMonitor::disconnectSessionSignals()
{
    QDBusConnection bus = QDBusConnection::systemBus();
    bus.disconnect(QString::fromLatin1(login1Service),
                   QString::fromLatin1(login1ManagerPath),
                   QString::fromLatin1(login1ManagerInterface),
                   QStringLiteral("PrepareForSleep"),
                   this,
                   SLOT(handlePrepareForSleep(bool)));

    if (!m_sessionPath.isEmpty()) {
        bus.disconnect(QString::fromLatin1(login1Service),
                       m_sessionPath,
                       QString::fromLatin1(login1SessionInterface),
                       QStringLiteral("Lock"),
                       this,
                       SLOT(handleLock()));
        bus.disconnect(QString::fromLatin1(login1Service),
                       m_sessionPath,
                       QString::fromLatin1(dbusPropertiesInterface),
                       QStringLiteral("PropertiesChanged"),
                       this,
                       SLOT(handlePropertiesChanged(QString, QVariantMap, QStringList)));
    }
}

void SessionMonitor::handleLock()
{
    emit lockRequested();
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
    Q_UNUSED(invalidatedProperties)

    if (interfaceName != QLatin1String(login1SessionInterface))
        return;

    const auto locked = changedProperties.constFind(QStringLiteral("LockedHint"));
    if (locked != changedProperties.constEnd())
        setLockedHintValue(locked->toBool());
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
