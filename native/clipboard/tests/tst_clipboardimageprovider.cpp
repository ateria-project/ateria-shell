#include "../clipboardimageprovider.h"

#include <QDir>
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
    void keepsSmallImagesAtTheirSize();
    void rejectsInvalidId();
    void reportsMissingImage();
    void reportsCorruptImage();
};

namespace {

QString writeImage(const QTemporaryDir &directory, qint64 id, const QImage &image)
{
    const QString path = directory.filePath(QString::number(id) + QStringLiteral(".png"));
    return image.save(path, "png") ? path : QString();
}

QQuickTextureFactory *waitForTexture(QQuickImageResponse *response)
{
    QSignalSpy finished(response, &QQuickImageResponse::finished);
    if (finished.count() == 0)
        finished.wait(5000);
    return response->textureFactory();
}

} // namespace

void ClipboardImageProviderTest::decodesAndScalesImage()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    QImage image(512, 320, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::red);
    QVERIFY(!writeImage(directory, 1, image).isEmpty());

    ClipboardImageProvider provider(directory.path());
    QQuickImageResponse *response = provider.requestImageResponse(QStringLiteral("1"), QSize());
    QVERIFY(response != nullptr);

    QQuickTextureFactory *factory = waitForTexture(response);
    QVERIFY2(response->errorString().isEmpty(), qPrintable(response->errorString()));
    QVERIFY(factory != nullptr);
    QCOMPARE(factory->image().size(), QSize(256, 160));
    QCOMPARE(factory->image().pixelColor(0, 0), QColor(Qt::red));
    delete factory;
    delete response;
}

void ClipboardImageProviderTest::keepsSmallImagesAtTheirSize()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    QImage image(100, 50, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::blue);
    QVERIFY(!writeImage(directory, 2, image).isEmpty());

    ClipboardImageProvider provider(directory.path());
    QQuickImageResponse *response = provider.requestImageResponse(QStringLiteral("2"), QSize());
    QVERIFY(response != nullptr);

    QQuickTextureFactory *factory = waitForTexture(response);
    QVERIFY(factory != nullptr);
    QCOMPARE(factory->image().size(), QSize(100, 50));
    delete factory;
    delete response;
}

void ClipboardImageProviderTest::rejectsInvalidId()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    ClipboardImageProvider provider(directory.path());
    for (const QString &id : {QStringLiteral("not-an-id"), QStringLiteral("0"),
                              QStringLiteral("-4")}) {
        QQuickImageResponse *response = provider.requestImageResponse(id, QSize());
        QVERIFY(response != nullptr);

        QSignalSpy finished(response, &QQuickImageResponse::finished);
        QTRY_COMPARE_WITH_TIMEOUT(finished.count(), 1, 5000);
        QVERIFY(!response->errorString().isEmpty());
        QVERIFY(response->textureFactory() == nullptr);
        delete response;
    }
}

void ClipboardImageProviderTest::reportsMissingImage()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    ClipboardImageProvider provider(directory.path());
    QQuickImageResponse *response = provider.requestImageResponse(QStringLiteral("9"), QSize());
    QVERIFY(response != nullptr);

    QSignalSpy finished(response, &QQuickImageResponse::finished);
    QTRY_COMPARE_WITH_TIMEOUT(finished.count(), 1, 5000);
    QVERIFY(!response->errorString().isEmpty());
    QVERIFY(response->textureFactory() == nullptr);
    delete response;
}

void ClipboardImageProviderTest::reportsCorruptImage()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    QFile file(directory.filePath(QStringLiteral("3.png")));
    QVERIFY(file.open(QIODevice::WriteOnly));
    file.write("this is not an image");
    file.close();

    ClipboardImageProvider provider(directory.path());
    QQuickImageResponse *response = provider.requestImageResponse(QStringLiteral("3"), QSize());
    QVERIFY(response != nullptr);

    QSignalSpy finished(response, &QQuickImageResponse::finished);
    QTRY_COMPARE_WITH_TIMEOUT(finished.count(), 1, 5000);
    QVERIFY(!response->errorString().isEmpty());
    QVERIFY(response->textureFactory() == nullptr);
    delete response;
}

QTEST_MAIN(ClipboardImageProviderTest)

#include "tst_clipboardimageprovider.moc"
