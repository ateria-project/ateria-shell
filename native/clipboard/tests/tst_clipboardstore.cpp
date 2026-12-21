#include "../clipboardstore.h"

#include <QBuffer>
#include <QFile>
#include <QFileInfo>
#include <QImage>
#include <QTemporaryDir>
#include <QtTest>

#include <memory>

class ClipboardStoreTest : public QObject
{
    Q_OBJECT

private slots:
    void init();
    void cleanup();
    void startsEmpty();
    void storesTextNewestFirst();
    void duplicateTextIsReplaced();
    void storesImagesWithMetadata();
    void storesEncodedImageData();
    void persistsAcrossInstances();
    void keepsEverythingByDefault();
    void prunesToMaximumEntries();
    void prunesImagesOverByteBudget();
    void removeDeletesImageFile();
    void clearRemovesEverything();
    void touchMovesEntryToFront();
    void loadDropsMissingImageFiles();
    void invalidIndexIsPreserved();
    void textPreviewIsSingleLine();

private:
    QString storeDirectory() const;
    static QImage testImage(const QColor &color, const QSize &size = QSize(64, 48));

    std::unique_ptr<QTemporaryDir> m_temporary;
};

void ClipboardStoreTest::init()
{
    m_temporary = std::make_unique<QTemporaryDir>();
    QVERIFY(m_temporary->isValid());
}

void ClipboardStoreTest::cleanup()
{
    m_temporary.reset();
}

QString ClipboardStoreTest::storeDirectory() const
{
    return m_temporary->filePath(QStringLiteral("clipboard"));
}

QImage ClipboardStoreTest::testImage(const QColor &color, const QSize &size)
{
    QImage image(size, QImage::Format_ARGB32_Premultiplied);
    image.fill(color);
    return image;
}

void ClipboardStoreTest::startsEmpty()
{
    ClipboardStore store(storeDirectory());
    QVERIFY(store.available());
    QCOMPARE(store.count(), 0);
    QVERIFY(store.entries().isEmpty());
    QVERIFY(store.lastError().isEmpty());
}

void ClipboardStoreTest::storesTextNewestFirst()
{
    ClipboardStore store(storeDirectory());
    QVERIFY(store.addText(QStringLiteral("first")));
    QVERIFY(store.addText(QStringLiteral("second")));

    QCOMPARE(store.count(), 2);
    const QVariantList entries = store.entries();
    const QVariantMap newest = entries.at(0).toMap();
    const QVariantMap oldest = entries.at(1).toMap();
    QCOMPARE(newest.value(QStringLiteral("preview")).toString(), QStringLiteral("second"));
    QCOMPARE(newest.value(QStringLiteral("kind")).toString(), QStringLiteral("text"));
    QCOMPARE(oldest.value(QStringLiteral("preview")).toString(), QStringLiteral("first"));
    QVERIFY(newest.value(QStringLiteral("id")).toLongLong()
            > oldest.value(QStringLiteral("id")).toLongLong());
}

void ClipboardStoreTest::duplicateTextIsReplaced()
{
    ClipboardStore store(storeDirectory());
    QVERIFY(store.addText(QStringLiteral("same")));
    const qint64 firstId = store.entries().at(0).toMap().value(QStringLiteral("id")).toLongLong();
    QVERIFY(store.addText(QStringLiteral("other")));
    QVERIFY(store.addText(QStringLiteral("same")));

    QCOMPARE(store.count(), 2);
    QCOMPARE(store.entries().at(0).toMap().value(QStringLiteral("preview")).toString(),
             QStringLiteral("same"));
    QVERIFY(store.entries().at(0).toMap().value(QStringLiteral("id")).toLongLong() != firstId);
}

void ClipboardStoreTest::storesImagesWithMetadata()
{
    ClipboardStore store(storeDirectory());
    QVERIFY(store.addImage(testImage(Qt::red, QSize(320, 200))));

    QCOMPARE(store.count(), 1);
    const QVariantMap entry = store.entries().at(0).toMap();
    QCOMPARE(entry.value(QStringLiteral("kind")).toString(), QStringLiteral("image"));
    QCOMPARE(entry.value(QStringLiteral("mediaFormat")).toString(), QStringLiteral("png"));
    QCOMPARE(entry.value(QStringLiteral("mediaWidth")).toInt(), 320);
    QCOMPARE(entry.value(QStringLiteral("mediaHeight")).toInt(), 200);
    QVERIFY(!entry.value(QStringLiteral("mediaSize")).toString().isEmpty());
    QVERIFY(entry.value(QStringLiteral("preview")).toString().contains(QStringLiteral("png")));
    QVERIFY(QFile::exists(store.imagePath(entry.value(QStringLiteral("id")).toLongLong())));
}

void ClipboardStoreTest::storesEncodedImageData()
{
    QImage image(80, 60, QImage::Format_ARGB32);
    image.fill(Qt::darkRed);
    QByteArray png;
    QBuffer buffer(&png);
    QVERIFY(buffer.open(QIODevice::WriteOnly));
    QVERIFY(image.save(&buffer, "png"));

    ClipboardStore store(storeDirectory());
    QVERIFY(store.addImageData(png));

    QCOMPARE(store.count(), 1);
    const QVariantMap entry = store.entries().at(0).toMap();
    QCOMPARE(entry.value(QStringLiteral("mediaWidth")).toInt(), 80);
    QCOMPARE(entry.value(QStringLiteral("mediaHeight")).toInt(), 60);
    const QString path = store.imagePath(entry.value(QStringLiteral("id")).toLongLong());
    QCOMPARE(QFileInfo(path).size(), qint64(png.size()));
}

void ClipboardStoreTest::persistsAcrossInstances()
{
    qint64 imageId = 0;
    {
        ClipboardStore store(storeDirectory());
        QVERIFY(store.addText(QStringLiteral("remember me")));
        QVERIFY(store.addImage(testImage(Qt::blue)));
        imageId = store.entries().at(0).toMap().value(QStringLiteral("id")).toLongLong();
    }

    ClipboardStore reopened(storeDirectory());
    QCOMPARE(reopened.count(), 2);
    QCOMPARE(reopened.entries().at(0).toMap().value(QStringLiteral("kind")).toString(),
             QStringLiteral("image"));
    QCOMPARE(reopened.entries().at(1).toMap().value(QStringLiteral("preview")).toString(),
             QStringLiteral("remember me"));
    QVERIFY(reopened.entry(imageId).has_value());

    // Ids keep increasing after a reload so cached thumbnails cannot alias.
    QVERIFY(reopened.addText(QStringLiteral("next")));
    QVERIFY(reopened.entries().at(0).toMap().value(QStringLiteral("id")).toLongLong() > imageId);
}

void ClipboardStoreTest::keepsEverythingByDefault()
{
    ClipboardStore store(storeDirectory());
    for (int i = 0; i < 20; ++i)
        QVERIFY(store.addText(QStringLiteral("entry %1").arg(i)));

    QCOMPARE(store.count(), 20);
}

void ClipboardStoreTest::prunesToMaximumEntries()
{
    ClipboardStore store(storeDirectory());
    store.setMaximumEntries(3);
    for (int i = 0; i < 5; ++i)
        QVERIFY(store.addText(QStringLiteral("entry %1").arg(i)));

    QCOMPARE(store.count(), 3);
    QCOMPARE(store.entries().at(0).toMap().value(QStringLiteral("preview")).toString(),
             QStringLiteral("entry 4"));
    QCOMPARE(store.entries().at(2).toMap().value(QStringLiteral("preview")).toString(),
             QStringLiteral("entry 2"));
}

void ClipboardStoreTest::prunesImagesOverByteBudget()
{
    ClipboardStore store(storeDirectory());
    QVERIFY(store.addImage(testImage(Qt::red, QSize(200, 200))));
    const qint64 firstId = store.entries().at(0).toMap().value(QStringLiteral("id")).toLongLong();
    const qint64 firstBytes = QFileInfo(store.imagePath(firstId)).size();
    QVERIFY(firstBytes > 0);

    // Room for exactly one image: the oldest is pruned when the next arrives.
    store.setMaximumImageBytes(firstBytes + 10);
    QVERIFY(store.addImage(testImage(Qt::green, QSize(200, 200))));

    QCOMPARE(store.count(), 1);
    QVERIFY(!QFile::exists(store.imagePath(firstId)));
}

void ClipboardStoreTest::removeDeletesImageFile()
{
    ClipboardStore store(storeDirectory());
    QVERIFY(store.addImage(testImage(Qt::magenta)));
    const qint64 id = store.entries().at(0).toMap().value(QStringLiteral("id")).toLongLong();
    const QString path = store.imagePath(id);
    QVERIFY(QFile::exists(path));

    QVERIFY(store.remove(id));
    QCOMPARE(store.count(), 0);
    QVERIFY(!QFile::exists(path));
    QVERIFY(!store.remove(id));
}

void ClipboardStoreTest::clearRemovesEverything()
{
    QString imagePath;
    {
        ClipboardStore store(storeDirectory());
        QVERIFY(store.addText(QStringLiteral("text")));
        QVERIFY(store.addImage(testImage(Qt::cyan)));
        imagePath = store.imagePath(
            store.entries().at(0).toMap().value(QStringLiteral("id")).toLongLong());
        QVERIFY(QFile::exists(imagePath));
        store.clear();
        QCOMPARE(store.count(), 0);
    }

    QVERIFY(!QFile::exists(imagePath));
    ClipboardStore reopened(storeDirectory());
    QCOMPARE(reopened.count(), 0);
}

void ClipboardStoreTest::touchMovesEntryToFront()
{
    ClipboardStore store(storeDirectory());
    QVERIFY(store.addText(QStringLiteral("older")));
    QVERIFY(store.addText(QStringLiteral("newer")));
    const qint64 olderId =
        store.entries().at(1).toMap().value(QStringLiteral("id")).toLongLong();

    QVERIFY(store.touch(olderId));
    QCOMPARE(store.entries().at(0).toMap().value(QStringLiteral("id")).toLongLong(), olderId);
    QCOMPARE(store.count(), 2);
}

void ClipboardStoreTest::loadDropsMissingImageFiles()
{
    QString imagePath;
    {
        ClipboardStore store(storeDirectory());
        QVERIFY(store.addImage(testImage(Qt::yellow)));
        imagePath = store.imagePath(
            store.entries().at(0).toMap().value(QStringLiteral("id")).toLongLong());
    }
    QVERIFY(QFile::remove(imagePath));

    ClipboardStore reopened(storeDirectory());
    QCOMPARE(reopened.count(), 0);
}

void ClipboardStoreTest::invalidIndexIsPreserved()
{
    const QString directory = storeDirectory();
    QVERIFY(QDir().mkpath(directory));
    QFile index(directory + QStringLiteral("/history.json"));
    QVERIFY(index.open(QIODevice::WriteOnly));
    index.write("this is not json");
    index.close();

    ClipboardStore store(directory);
    QCOMPARE(store.count(), 0);
    QVERIFY(!store.lastError().isEmpty());
    QVERIFY(QFile::exists(directory + QStringLiteral("/history.json.corrupt")));
}

void ClipboardStoreTest::textPreviewIsSingleLine()
{
    ClipboardStore store(storeDirectory());
    QVERIFY(store.addText(QStringLiteral("line one\nline two\tthree")));
    QCOMPARE(store.entries().at(0).toMap().value(QStringLiteral("preview")).toString(),
             QStringLiteral("line one line two three"));

    QVERIFY(store.addText(QString(120, QLatin1Char('a'))));
    QCOMPARE(store.entries().at(0).toMap().value(QStringLiteral("preview")).toString().size(), 100);
}

QTEST_GUILESS_MAIN(ClipboardStoreTest)

#include "tst_clipboardstore.moc"
