#include "../clipboardimageprovider.h"

#include <QBuffer>
#include <QFile>
#include <QImage>
#include <QQuickImageResponse>
#include <QQuickTextureFactory>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QtTest>

class ClipboardImageProviderTest : public QObject
{
    Q_OBJECT

private slots:
    void decodesAndScalesImage();
    void rejectsInvalidId();
    void reportsDecoderFailure();
};

namespace {

QString writeCliphistMock(const QTemporaryDir &directory, const QByteArray &payload, int exitCode)
{
    const QString payloadPath = directory.filePath(QStringLiteral("payload.bin"));
    QFile payloadFile(payloadPath);
    if (!payloadFile.open(QIODevice::WriteOnly))
        return {};

    payloadFile.write(payload);
    payloadFile.close();

    const QString scriptPath = directory.filePath(QStringLiteral("cliphist-mock"));
    QFile script(scriptPath);
    if (!script.open(QIODevice::WriteOnly | QIODevice::Text))
        return {};

    if (exitCode == 0) {
        script.write("#!/bin/sh\ncat \"");
        script.write(payloadPath.toUtf8());
        script.write("\"\n");
    } else {
        script.write("#!/bin/sh\nexit 1\n");
    }
    script.close();
    script.setPermissions(script.permissions() | QFileDevice::ExeOwner);
    return scriptPath;
}

QByteArray imagePayload()
{
    QImage image(512, 320, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::red);
    QByteArray data;
    QBuffer buffer(&data);
    buffer.open(QIODevice::WriteOnly);
    image.save(&buffer, "png");
    return data;
}

} // namespace

void ClipboardImageProviderTest::decodesAndScalesImage()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    const QString mock = writeCliphistMock(directory, imagePayload(), 0);
    QVERIFY(!mock.isEmpty());

    ClipboardImageProvider provider(mock);
    QQuickImageResponse *response = provider.requestImageResponse(QStringLiteral("1"), QSize());
    QVERIFY(response != nullptr);

    QSignalSpy finished(response, &QQuickImageResponse::finished);
    QTRY_COMPARE_WITH_TIMEOUT(finished.count(), 1, 5000);
    QVERIFY2(response->errorString().isEmpty(), qPrintable(response->errorString()));

    QQuickTextureFactory *factory = response->textureFactory();
    QVERIFY(factory != nullptr);
    QCOMPARE(factory->image().size(), QSize(256, 160));
    QCOMPARE(factory->image().pixelColor(0, 0), QColor(Qt::red));
    delete factory;
    delete response;
}

void ClipboardImageProviderTest::rejectsInvalidId()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    const QString mock = writeCliphistMock(directory, imagePayload(), 0);
    QVERIFY(!mock.isEmpty());

    ClipboardImageProvider provider(mock);
    QQuickImageResponse *response =
        provider.requestImageResponse(QStringLiteral("not-an-id"), QSize());
    QVERIFY(response != nullptr);

    QSignalSpy finished(response, &QQuickImageResponse::finished);
    QTRY_COMPARE_WITH_TIMEOUT(finished.count(), 1, 5000);
    QVERIFY(!response->errorString().isEmpty());
    QVERIFY(response->textureFactory() == nullptr);
    delete response;
}

void ClipboardImageProviderTest::reportsDecoderFailure()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    const QString mock = writeCliphistMock(directory, {}, 1);
    QVERIFY(!mock.isEmpty());

    ClipboardImageProvider provider(mock);
    QQuickImageResponse *response = provider.requestImageResponse(QStringLiteral("2"), QSize());
    QVERIFY(response != nullptr);

    QSignalSpy finished(response, &QQuickImageResponse::finished);
    QTRY_COMPARE_WITH_TIMEOUT(finished.count(), 1, 5000);
    QVERIFY(!response->errorString().isEmpty());
    QVERIFY(response->textureFactory() == nullptr);
    delete response;
}

QTEST_MAIN(ClipboardImageProviderTest)

#include "tst_clipboardimageprovider.moc"
