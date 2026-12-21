#include "files.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QLoggingCategory>

Q_LOGGING_CATEGORY(logFiles, "ateria.files", QtWarningMsg)

Files::Files(QObject *parent)
    : QObject(parent)
{
}

bool Files::mkpath(const QString &path)
{
    if (path.trimmed().isEmpty())
        return fail(QStringLiteral("Cannot create an empty directory path."));

    QDir directory(path);
    if (directory.exists())
        return succeed();

    if (!QDir().mkpath(path)) {
        return fail(QStringLiteral("Could not create directory: %1").arg(path));
    }

    return succeed();
}

bool Files::removeFile(const QString &path)
{
    if (path.trimmed().isEmpty())
        return fail(QStringLiteral("Cannot remove an empty file path."));

    const QFileInfo info(path);
    if (!info.exists() && !info.isSymLink())
        return succeed();

    if (!info.isFile() && !info.isSymLink())
        return fail(QStringLiteral("Refusing to remove a non-file path: %1").arg(path));

    if (!QFile::remove(path))
        return fail(QStringLiteral("Could not remove file: %1").arg(path));

    return succeed();
}

QString Files::lastError() const
{
    return m_lastError;
}

bool Files::fail(const QString &message)
{
    if (m_lastError != message) {
        m_lastError = message;
        emit lastErrorChanged();
    }
    qCWarning(logFiles) << m_lastError;
    return false;
}

bool Files::succeed()
{
    if (!m_lastError.isEmpty()) {
        m_lastError.clear();
        emit lastErrorChanged();
    }
    return true;
}
