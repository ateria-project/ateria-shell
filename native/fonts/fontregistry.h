#pragma once

#include <QObject>
#include <QString>
#include <QtQmlIntegration>

class FontRegistry : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit FontRegistry(QObject *parent = nullptr);

    Q_INVOKABLE void apply(const QString &uiFamily, const QString &emojiFamilies);
};
