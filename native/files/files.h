#pragma once

#include <QObject>
#include <QString>
#include <QtQmlIntegration>

// Small filesystem operations used by QML services where invoking coreutils
// would add a process and shell surface for no benefit.
class Files : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    explicit Files(QObject *parent = nullptr);

    Q_INVOKABLE bool mkpath(const QString &path);
    Q_INVOKABLE bool removeFile(const QString &path);

    [[nodiscard]] QString lastError() const;

signals:
    void lastErrorChanged();

private:
    bool fail(const QString &message);
    bool succeed();

    QString m_lastError;
};
