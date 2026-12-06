#include "iconsearch.h"

#include <QDir>
#include <QDirIterator>
#include <QFileInfo>
#include <QHash>
#include <QSet>
#include <QtConcurrentRun>

namespace {

QString cleanRoot(const QString &value)
{
    QString path = value.trimmed();
    while (path.size() > 1 && path.endsWith(u'/'))
        path.chop(1);
    return path;
}

QString normalizedName(const QString &value)
{
    QString name = value.trimmed().toLower();
    for (const QString &suffix : {QStringLiteral(".png"), QStringLiteral(".svg"), QStringLiteral(".xpm")}) {
        if (name.endsWith(suffix)) {
            name.chop(suffix.size());
            break;
        }
    }
    return name;
}

QString extension(const QString &path)
{
    const QFileInfo info(path);
    return info.suffix().toLower();
}

bool supportedExtension(const QString &path)
{
    const QString suffix = extension(path);
    return suffix == QStringLiteral("png") || suffix == QStringLiteral("svg")
        || suffix == QStringLiteral("xpm");
}

QVariantMap scanIconRoots(const QStringList &names, const QStringList &roots)
{
    QSet<QString> requested;
    for (const QString &name : names) {
        const QString normalized = normalizedName(name);
        if (!normalized.isEmpty() && !normalized.contains(u'/'))
            requested.insert(normalized);
    }

    QVariantMap result;
    if (requested.isEmpty())
        return result;

    QHash<QString, QStringList> candidates;
    QSet<QString> seen;
    for (const QString &rootValue : roots) {
        const QString root = cleanRoot(rootValue);
        if (root.isEmpty() || !QDir(root).exists())
            continue;

        QDirIterator iterator(root,
                              QDir::Files | QDir::NoDotAndDotDot,
                              QDirIterator::Subdirectories);
        while (iterator.hasNext()) {
            const QString path = iterator.next();
            if (!supportedExtension(path))
                continue;

            const QString name = normalizedName(QFileInfo(path).completeBaseName());
            if (!requested.contains(name))
                continue;

            const QString key = QStringLiteral("icon:") + name;
            const QString uniqueKey = key + u'\x1f' + path;
            if (seen.contains(uniqueKey))
                continue;
            seen.insert(uniqueKey);
            candidates[key].append(path);
        }
    }

    for (auto iterator = candidates.cbegin(); iterator != candidates.cend(); ++iterator)
        result.insert(iterator.key(), iterator.value());
    return result;
}

} // namespace

IconSearch::IconSearch(QObject *parent)
    : QObject(parent)
{
    connect(&m_watcher, &QFutureWatcher<QVariantMap>::finished, this, [this] {
        emit finished(m_watcher.result());
    });
}

bool IconSearch::search(const QStringList &names, const QStringList &roots)
{
    if (m_watcher.isRunning())
        return false;

    m_watcher.setFuture(QtConcurrent::run([names, roots] {
        return scanIconRoots(names, roots);
    }));
    return true;
}
