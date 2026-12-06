#include "../cavaspectrum.h"

#include <QSignalSpy>
#include <QtTest>

class CavaSpectrumTest : public QObject
{
    Q_OBJECT

private slots:
    void parsesAndClampsValues();
    void coalescesRepeatedSilence();
    void ignoresMalformedFrames();
    void beginStreamKeepsValues();
    void resetClearsValues();
};

void CavaSpectrumTest::parsesAndClampsValues()
{
    CavaSpectrum spectrum;
    QSignalSpy valuesSpy(&spectrum, &CavaSpectrum::valuesChanged);
    QSignalSpy silentSpy(&spectrum, &CavaSpectrum::silentChanged);

    QVERIFY(spectrum.consumeLine(QStringLiteral("0;500;1000;bad;-200;")));
    QCOMPARE(spectrum.values().size(), 5);
    QCOMPARE(spectrum.values().at(0).toDouble(), 0.0);
    QCOMPARE(spectrum.values().at(1).toDouble(), 0.5);
    QCOMPARE(spectrum.values().at(2).toDouble(), 1.0);
    QCOMPARE(spectrum.values().at(3).toDouble(), 0.0);
    QCOMPARE(spectrum.values().at(4).toDouble(), 0.0);
    QCOMPARE(valuesSpy.count(), 1);
    QCOMPARE(silentSpy.count(), 1);
    QVERIFY(!spectrum.silent());
    QVERIFY(spectrum.lastFrameAt() > 0);
}

void CavaSpectrumTest::coalescesRepeatedSilence()
{
    CavaSpectrum spectrum;
    QVERIFY(spectrum.consumeLine(QStringLiteral("0;500;0;")));
    QVERIFY(!spectrum.silent());
    QVERIFY(spectrum.consumeLine(QStringLiteral("0;0;0;")));
    QVERIFY(spectrum.silent());
    const qint64 firstFrame = spectrum.lastFrameAt();
    QTest::qWait(2);
    QVERIFY(!spectrum.consumeLine(QStringLiteral("0;0;0;")));
    QVERIFY(spectrum.lastFrameAt() >= firstFrame);
}

void CavaSpectrumTest::ignoresMalformedFrames()
{
    CavaSpectrum spectrum;
    QVERIFY(!spectrum.consumeLine(QString()));
    QVERIFY(!spectrum.consumeLine(QStringLiteral(";;;")));
    QVERIFY(spectrum.values().isEmpty());
}

void CavaSpectrumTest::beginStreamKeepsValues()
{
    CavaSpectrum spectrum;
    QVERIFY(spectrum.consumeLine(QStringLiteral("500;")));
    const QVariantList previous = spectrum.values();

    spectrum.beginStream();
    QCOMPARE(spectrum.values(), previous);
    QVERIFY(!spectrum.silent());
    QVERIFY(spectrum.lastFrameAt() > 0);
}

void CavaSpectrumTest::resetClearsValues()
{
    CavaSpectrum spectrum;
    QVERIFY(spectrum.consumeLine(QStringLiteral("500;")));
    QVERIFY(!spectrum.values().isEmpty());

    QSignalSpy valuesSpy(&spectrum, &CavaSpectrum::valuesChanged);
    spectrum.reset();
    QVERIFY(spectrum.values().isEmpty());
    QVERIFY(spectrum.silent());
    QCOMPARE(valuesSpy.count(), 1);
}

QTEST_GUILESS_MAIN(CavaSpectrumTest)

#include "tst_cavaspectrum.moc"
