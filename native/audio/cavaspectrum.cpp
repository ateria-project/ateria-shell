#include "cavaspectrum.h"

#include <QDateTime>

#include <algorithm>
#include <cmath>

CavaSpectrum::CavaSpectrum(QObject *parent)
    : QObject(parent)
{
}

QVariantList CavaSpectrum::values() const
{
    return m_values;
}

bool CavaSpectrum::silent() const
{
    return m_silent;
}

qint64 CavaSpectrum::lastFrameAt() const
{
    return m_lastFrameAt;
}

bool CavaSpectrum::consumeLine(const QString &line)
{
    const auto fields = QStringView(line).split(u';', Qt::SkipEmptyParts);
    QVariantList frame;
    frame.reserve(fields.size());
    bool silent = true;

    for (const QStringView field : fields) {
        bool ok = false;
        const double raw = field.toDouble(&ok);
        double normalized = ok && std::isfinite(raw) ? raw / 1000.0 : 0.0;
        normalized = std::clamp(normalized, 0.0, 1.0);
        if (normalized > 0.001)
            silent = false;
        frame.append(normalized);
    }

    if (frame.isEmpty())
        return false;

    setLastFrameAt(QDateTime::currentMSecsSinceEpoch());
    if (silent && m_silent)
        return false;

    m_values = std::move(frame);
    emit valuesChanged();
    setSilent(silent);
    return true;
}

void CavaSpectrum::beginStream()
{
    setLastFrameAt(QDateTime::currentMSecsSinceEpoch());
    setSilent(false);
}

void CavaSpectrum::reset()
{
    setLastFrameAt(QDateTime::currentMSecsSinceEpoch());
    setSilent(true);
    clearValues();
}

void CavaSpectrum::setSilent(bool silent)
{
    if (m_silent == silent)
        return;
    m_silent = silent;
    emit silentChanged();
}

void CavaSpectrum::setLastFrameAt(qint64 timestamp)
{
    if (m_lastFrameAt == timestamp)
        return;
    m_lastFrameAt = timestamp;
    emit lastFrameAtChanged();
}

void CavaSpectrum::clearValues()
{
    if (m_values.isEmpty())
        return;
    m_values.clear();
    emit valuesChanged();
}
