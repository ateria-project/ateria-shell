#include "../iconsearch.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QtTest>

class IconSearchTest : public QObject
{
    Q_OBJECT

private slots:
    void findsMatchingFilesAcrossRoots();
    void ignoresUnsupportedAndUnrelatedFiles();
    void returnsNothingForUnknownNames();
};

namespace {

QString writeFile(const QString &path)
{
    QDir().mkpath(QFileInfo(path).absolutePath());
    QFile file(path);
    if (!file.open(QIODevice::WriteOnly))
        return {};
    file.write("x");
    file.close();
    return path;
}

} // namespace

void IconSearchTest::findsMatchingFilesAcrossRoots()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    const QString first = writeFile(directory.filePath(QStringLiteral("icons/hicolor/48x48/apps/example.svg")));
    const QString second = writeFile(directory.filePath(QStringLiteral("pixmaps/example.png")));
    const QString other = writeFile(directory.filePath(QStringLiteral("icons/Papirus/apps/example.xpm")));
    QVERIFY(!first.isEmpty() && !second.isEmpty() && !other.isEmpty());

    IconSearch search;
    QSignalSpy finishedSpy(&search, &IconSearch::finished);
    QVERIFY(search.search({QStringLiteral("example")},
                          {directory.filePath(QStringLiteral("icons")),
                           directory.filePath(QStringLiteral("pixmaps"))}));
    QTRY_COMPARE_WITH_TIMEOUT(finishedSpy.count(), 1, 5000);

    const QVariantMap result = finishedSpy.constFirst().constFirst().toMap();
    const QStringList values = result.value(QStringLiteral("icon:example")).toStringList();
    QCOMPARE(values.size(), 3);
    QVERIFY(values.contains(first));
    QVERIFY(values.contains(second));
    QVERIFY(values.contains(other));
}

void IconSearchTest::ignoresUnsupportedAndUnrelatedFiles()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    writeFile(directory.filePath(QStringLiteral("icons/example.txt")));
    writeFile(directory.filePath(QStringLiteral("icons/example.svg.bak")));
    writeFile(directory.filePath(QStringLiteral("icons/other.svg")));

    IconSearch search;
    QSignalSpy finishedSpy(&search, &IconSearch::finished);
    QVERIFY(search.search({QStringLiteral("example")}, {directory.filePath(QStringLiteral("icons"))}));
    QTRY_COMPARE_WITH_TIMEOUT(finishedSpy.count(), 1, 5000);
    QVERIFY(finishedSpy.constFirst().constFirst().toMap().isEmpty());
}

void IconSearchTest::returnsNothingForUnknownNames()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());
    writeFile(directory.filePath(QStringLiteral("icons/example.svg")));

    IconSearch search;
    QSignalSpy finishedSpy(&search, &IconSearch::finished);
    QVERIFY(search.search({QStringLiteral("missing")}, {directory.filePath(QStringLiteral("icons"))}));
    QTRY_COMPARE_WITH_TIMEOUT(finishedSpy.count(), 1, 5000);
    QVERIFY(finishedSpy.constFirst().constFirst().toMap().isEmpty());
}

QTEST_GUILESS_MAIN(IconSearchTest)

#include "tst_iconsearch.moc"
