#pragma once

#include <QObject>
#include <QVariantList>
#include <QtQmlIntegration>

// Parses Cava's ASCII frame output without creating a JS array per frame.
class CavaSpectrum : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QVariantList values READ values NOTIFY valuesChanged)
    Q_PROPERTY(bool silent READ silent NOTIFY silentChanged)
    Q_PROPERTY(qint64 lastFrameAt READ lastFrameAt NOTIFY lastFrameAtChanged)

public:
    explicit CavaSpectrum(QObject *parent = nullptr);

    QVariantList values() const;
    bool silent() const;
    qint64 lastFrameAt() const;

    Q_INVOKABLE bool consumeLine(const QString &line);
    Q_INVOKABLE void beginStream();
    Q_INVOKABLE void reset();

signals:
    void valuesChanged();
    void silentChanged();
    void lastFrameAtChanged();

private:
    void setSilent(bool silent);
    void setLastFrameAt(qint64 timestamp);
    void clearValues();

    QVariantList m_values;
    bool m_silent = true;
    qint64 m_lastFrameAt = 0;
};
