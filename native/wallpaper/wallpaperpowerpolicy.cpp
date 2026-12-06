#include "wallpaperpowerpolicy.h"

void WallpaperPowerPolicy::setPowerState(bool powerSaver, bool onBattery)
{
    m_powerSaver = powerSaver;
    m_onBattery = onBattery;
}

bool WallpaperPowerPolicy::powerSaver() const
{
    return m_powerSaver;
}

bool WallpaperPowerPolicy::onBattery() const
{
    return m_onBattery;
}

bool WallpaperPowerPolicy::canTranscode(bool hardwareAvailable) const
{
    return !m_powerSaver && (hardwareAvailable || !m_onBattery);
}

bool WallpaperPowerPolicy::allowsSource(const QString &source, const QString &preferredSource) const
{
    return !m_onBattery || source == preferredSource;
}
