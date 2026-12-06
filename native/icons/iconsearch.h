#pragma once

#include <QFutureWatcher>
#include <QObject>
#include <QStringList>
#include <QVariantMap>
#include <QtQmlIntegration>

// Asynchronously scans the standard icon roots for the requested names. The
// resolver keeps the size/theme scoring in QML; this class only owns the
// expensive directory walk.
class IconSearch : public QObject
{
    Q_OBJECT
    QML_ELEMENT

public:
    explicit IconSearch(QObject *parent = nullptr);

    Q_INVOKABLE bool search(const QStringList &names, const QStringList &roots);

signals:
    void finished(const QVariantMap &candidates);

private:
    QFutureWatcher<QVariantMap> m_watcher;
};
