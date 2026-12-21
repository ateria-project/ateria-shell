#include "../clipboardhistory.h"

#include <QClipboard>
#include <QGuiApplication>
#include <QImage>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QtTest>

#include <memory>

class ClipboardHistoryTest : public QObject
{
    Q_OBJECT

private slots:
    void init();
    void cleanup();
    void capturesText();
    void capturesImage();
    void ignoresChangesWhenCaptureIsDisabled();
    void deduplicatesRepeatedText();
    void copyRaisesTheEntry();
    void removeAndClear();

private:
    std::unique_ptr<QTemporaryDir> m_temporary;
    std::unique_ptr<ClipboardHistory> m_history;
};

void ClipboardHistoryTest::init()
{
    QGuiApplication::clipboard()->clear();

    m_temporary = std::make_unique<QTemporaryDir>();
    QVERIFY(m_temporary->isValid());
    m_history = std::make_unique<ClipboardHistory>();
    m_history->setStoreDirectory(m_temporary->filePath(QStringLiteral("clipboard")));
    m_history->setCaptureEnabled(true);
}

void ClipboardHistoryTest::cleanup()
{
    m_history.reset();
    m_temporary.reset();
}

void ClipboardHistoryTest::capturesText()
{
    QGuiApplication::clipboard()->setText(QStringLiteral("hello clipboard"));

    QTRY_COMPARE(int(m_history->entries().size()), 1);
    const QVariantMap entry = m_history->entries().at(0).toMap();
    QCOMPARE(entry.value(QStringLiteral("kind")).toString(), QStringLiteral("text"));
    QCOMPARE(entry.value(QStringLiteral("preview")).toString(), QStringLiteral("hello clipboard"));
    QVERIFY(m_history->capturing());
}

void ClipboardHistoryTest::capturesImage()
{
    QImage image(40, 30, QImage::Format_ARGB32);
    image.fill(Qt::green);
    QGuiApplication::clipboard()->setImage(image);

    QTRY_COMPARE(int(m_history->entries().size()), 1);
    const QVariantMap entry = m_history->entries().at(0).toMap();
    QCOMPARE(entry.value(QStringLiteral("kind")).toString(), QStringLiteral("image"));
    QCOMPARE(entry.value(QStringLiteral("mediaWidth")).toInt(), 40);
    QCOMPARE(entry.value(QStringLiteral("mediaHeight")).toInt(), 30);
}

void ClipboardHistoryTest::ignoresChangesWhenCaptureIsDisabled()
{
    m_history->setCaptureEnabled(false);
    QVERIFY(!m_history->capturing());

    QGuiApplication::clipboard()->setText(QStringLiteral("ignored"));
    QTest::qWait(50);

    QCOMPARE(int(m_history->entries().size()), 0);
}

void ClipboardHistoryTest::deduplicatesRepeatedText()
{
    QGuiApplication::clipboard()->setText(QStringLiteral("same"));
    QTRY_COMPARE(int(m_history->entries().size()), 1);
    QGuiApplication::clipboard()->setText(QStringLiteral("other"));
    QTRY_COMPARE(int(m_history->entries().size()), 2);
    QGuiApplication::clipboard()->setText(QStringLiteral("same"));
    QTRY_COMPARE(int(m_history->entries().size()), 2);

    QCOMPARE(m_history->entries().at(0).toMap().value(QStringLiteral("preview")).toString(),
             QStringLiteral("same"));
}

void ClipboardHistoryTest::copyRaisesTheEntry()
{
    QGuiApplication::clipboard()->setText(QStringLiteral("first"));
    QTRY_COMPARE(int(m_history->entries().size()), 1);
    QGuiApplication::clipboard()->setText(QStringLiteral("second"));
    QTRY_COMPARE(int(m_history->entries().size()), 2);

    const qint64 firstId =
        m_history->entries().at(1).toMap().value(QStringLiteral("id")).toLongLong();
    QSignalSpy copied(m_history.get(), &ClipboardHistory::entryCopied);
    QVERIFY(m_history->copy(firstId));

    QCOMPARE(QGuiApplication::clipboard()->text(), QStringLiteral("first"));
    QCOMPARE(copied.count(), 1);
    QCOMPARE(int(m_history->entries().size()), 2);
    QCOMPARE(m_history->entries().at(0).toMap().value(QStringLiteral("id")).toLongLong(), firstId);
}

void ClipboardHistoryTest::removeAndClear()
{
    QGuiApplication::clipboard()->setText(QStringLiteral("one"));
    QTRY_COMPARE(int(m_history->entries().size()), 1);
    QGuiApplication::clipboard()->setText(QStringLiteral("two"));
    QTRY_COMPARE(int(m_history->entries().size()), 2);

    const qint64 oldestId =
        m_history->entries().at(1).toMap().value(QStringLiteral("id")).toLongLong();
    QVERIFY(m_history->remove(oldestId));
    QCOMPARE(int(m_history->entries().size()), 1);

    QSignalSpy cleared(m_history.get(), &ClipboardHistory::historyCleared);
    m_history->clear();
    QCOMPARE(int(m_history->entries().size()), 0);
    QCOMPARE(cleared.count(), 1);
}

int main(int argc, char *argv[])
{
    // Keep the default store directory away from the real cache.
    QTemporaryDir cache;
    qputenv("XDG_CACHE_HOME", cache.path().toUtf8());

    QGuiApplication app(argc, argv);
    ClipboardHistoryTest test;
    QTEST_SET_MAIN_SOURCE_PATH
    return QTest::qExec(&test, argc, argv);
}

#include "tst_clipboardhistory.moc"
