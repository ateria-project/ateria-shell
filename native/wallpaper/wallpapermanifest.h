#pragma once

#include <QJsonObject>
#include <QString>

/*
 * Versioned, atomic wallpaper cache manifest. Loading a missing file is not an
 * error; a corrupt or incompatible file is reported through lastError().
 */
class WallpaperManifest
{
public:
    static constexpr int CurrentVersion = 1;

    explicit WallpaperManifest(int version = CurrentVersion);

    void setDirectory(const QString &directory);
    QString path() const;

    bool load();
    bool save();

    QJsonObject entries() const;
    void setEntries(const QJsonObject &entries);

    QString lastError() const;

private:
    int m_version = CurrentVersion;
    QString m_directory;
    QJsonObject m_entries;
    QString m_lastError;
};
