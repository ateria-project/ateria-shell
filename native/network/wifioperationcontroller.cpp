#include "wifioperationcontroller.h"

#include <QCoreApplication>

#ifdef signals
#define ATERIA_RESTORE_QT_SIGNALS_KEYWORD
#undef signals
#endif
extern "C" {
#include <gio/gio.h>
}
#ifdef ATERIA_RESTORE_QT_SIGNALS_KEYWORD
#define signals Q_SIGNALS
#undef ATERIA_RESTORE_QT_SIGNALS_KEYWORD
#endif

namespace {

QString translate(const char *text)
{
    return QCoreApplication::translate("WifiManager", text);
}

} // namespace

WifiOperationController::WifiOperationController(QObject *parent)
    : QObject(parent)
{
    m_timeout.setSingleShot(true);
    m_timeout.setInterval(60000);
    connect(&m_timeout, &QTimer::timeout, this, [this] {
        if (m_cancellable)
            g_cancellable_cancel(m_cancellable);
        fail(translate("The Wi-Fi operation timed out. Try again."));
    });

    m_activationCheck.setSingleShot(true);
    m_activationCheck.setInterval(3000);
    m_activationCheck.setTimerType(Qt::CoarseTimer);
    connect(&m_activationCheck, &QTimer::timeout, this, [this] {
        emit activationCheckRequested();
    });
}

WifiOperationController::~WifiOperationController()
{
    m_timeout.stop();
    m_activationCheck.stop();
    releaseCancellable();
}

bool WifiOperationController::busy() const
{
    return m_busy;
}

QString WifiOperationController::currentOperation() const
{
    return m_currentOperation;
}

QString WifiOperationController::pendingNetworkId() const
{
    return m_pendingNetworkId;
}

QString WifiOperationController::pendingSsid() const
{
    return m_pendingSsid;
}

GCancellable *WifiOperationController::cancellable() const
{
    return m_cancellable;
}

quint64 WifiOperationController::generation() const
{
    return m_generation;
}

bool WifiOperationController::isCurrent(quint64 generation) const
{
    return m_busy && generation == m_generation;
}

bool WifiOperationController::activationAccepted() const
{
    return m_activationAccepted;
}

const QElapsedTimer &WifiOperationController::activationElapsed() const
{
    return m_activationElapsed;
}

bool WifiOperationController::begin(const QString &operation,
                                    const QString &networkId,
                                    const QString &ssid)
{
    if (m_busy)
        return false;

    releaseCancellable();
    m_cancellable = g_cancellable_new();
    ++m_generation;
    m_busy = true;
    m_activationAccepted = false;
    m_currentOperation = operation;
    m_pendingNetworkId = networkId;
    m_pendingSsid = ssid;
    m_timeout.start();

    emit busyChanged();
    emit currentOperationChanged();
    emit pendingChanged();
    return true;
}

void WifiOperationController::finish()
{
    m_timeout.stop();
    m_activationCheck.stop();
    releaseCancellable();

    const bool wasBusy = m_busy;
    const bool hadOperation = !m_currentOperation.isEmpty();
    const bool hadPending = !m_pendingNetworkId.isEmpty() || !m_pendingSsid.isEmpty();
    m_busy = false;
    m_activationAccepted = false;
    m_currentOperation.clear();
    m_pendingNetworkId.clear();
    m_pendingSsid.clear();
    ++m_generation;

    if (wasBusy)
        emit busyChanged();
    if (hadOperation)
        emit currentOperationChanged();
    if (hadPending)
        emit pendingChanged();
}

void WifiOperationController::fail(const QString &message)
{
    const QString operation = m_currentOperation;
    finish();
    emit failed(operation, message);
}

void WifiOperationController::cancel()
{
    if (!m_busy)
        return;
    if (m_cancellable)
        g_cancellable_cancel(m_cancellable);
    fail(translate("The Wi-Fi operation was cancelled."));
}

void WifiOperationController::markActivationAccepted()
{
    m_activationAccepted = true;
    m_activationElapsed.restart();
    m_activationCheck.start();
}

void WifiOperationController::releaseCancellable()
{
    if (!m_cancellable)
        return;
    g_object_unref(m_cancellable);
    m_cancellable = nullptr;
}
