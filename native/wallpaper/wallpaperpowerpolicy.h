#pragma once

#include <QString>

// Power-aware scheduling decisions for wallpaper video transcoding.
class WallpaperPowerPolicy
{
public:
    void setPowerState(bool powerSaver, bool onBattery);

    bool powerSaver() const;
    bool onBattery() const;
    bool canTranscode(bool hardwareAvailable) const;
    bool allowsSource(const QString &source, const QString &preferredSource) const;

private:
    bool m_powerSaver = false;
    bool m_onBattery = false;
};
