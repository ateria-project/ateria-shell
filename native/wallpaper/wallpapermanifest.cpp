#include "wallpapermanifest.h"

#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QSaveFile>

WallpaperManifest::WallpaperManifest(int version)
    : m_version(version)
{
}

void WallpaperManifest::setDirectory(const QString &directory)
{
    m_directory = directory;
}

QString WallpaperManifest::path() const
{
    return QDir(m_directory).filePath(QStringLiteral("manifest.json"));
}

bool WallpaperManifest::load()
{
    m_lastError.clear();
    m_entries = {};

    if (m_directory.isEmpty()) {
        m_lastError = QStringLiteral("The wallpaper cache directory is not configured.");
        return false;
    }

    QFile file(path());
    if (!file.exists())
        return true;
    if (!file.open(QIODevice::ReadOnly)) {
        m_lastError = QStringLiteral("Could not read the wallpaper manifest: %1").arg(file.errorString());
        return false;
    }

    const QJsonDocument document = QJsonDocument::fromJson(file.readAll());
    if (!document.isObject()) {
        m_lastError = QStringLiteral("The wallpaper manifest is not a JSON object.");
        return false;
    }

    const QJsonObject root = document.object();
    if (root.value(QStringLiteral("version")).toInt() < m_version
        || !root.value(QStringLiteral("entries")).isObject()) {
        m_lastError = QStringLiteral("The wallpaper manifest uses an incompatible version.");
        return false;
    }

    m_entries = root.value(QStringLiteral("entries")).toObject();
    return true;
}

bool WallpaperManifest::save()
{
    m_lastError.clear();
    if (m_directory.isEmpty()) {
        m_lastError = QStringLiteral("The wallpaper cache directory is not configured.");
        return false;
    }
    if (!QDir().mkpath(m_directory)) {
        m_lastError = QStringLiteral("Could not create the wallpaper cache directory.");
        return false;
    }

    QSaveFile file(path());
    if (!file.open(QIODevice::WriteOnly)) {
        m_lastError = QStringLiteral("Could not write the wallpaper manifest: %1").arg(file.errorString());
        return false;
    }

    const QJsonObject root{{QStringLiteral("version"), m_version},
                           {QStringLiteral("entries"), m_entries}};
    const QByteArray data = QJsonDocument(root).toJson(QJsonDocument::Compact) + '\n';
    if (file.write(data) != data.size()) {
        file.cancelWriting();
        m_lastError = QStringLiteral("Could not write the complete wallpaper manifest.");
        return false;
    }
    if (!file.commit()) {
        m_lastError = QStringLiteral("Could not commit the wallpaper manifest.");
        return false;
    }

    return true;
}

QJsonObject WallpaperManifest::entries() const
{
    return m_entries;
}

void WallpaperManifest::setEntries(const QJsonObject &entries)
{
    m_entries = entries;
}

QString WallpaperManifest::lastError() const
{
    return m_lastError;
}
