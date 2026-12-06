#include "../files.h"

#include <QDir>
#include <QFile>
#include <QTemporaryDir>
#include <QtTest>

class FilesTest : public QObject
{
    Q_OBJECT

private slots:
    void createsNestedDirectory();
    void removesExistingFile();
    void treatsMissingFileAsRemoved();
    void refusesToRemoveDirectories();
};

void FilesTest::createsNestedDirectory()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    Files files;
    const QString path = directory.filePath(QStringLiteral("a/b/c"));
    QVERIFY(files.mkpath(path));
    QVERIFY(QDir(path).exists());
    QVERIFY(files.mkpath(path));
}

void FilesTest::removesExistingFile()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    const QString path = directory.filePath(QStringLiteral("artwork.tmp"));
    QFile file(path);
    QVERIFY(file.open(QFile::WriteOnly));
    file.write("x");
    file.close();

    Files files;
    QVERIFY(files.removeFile(path));
    QVERIFY(!QFileInfo::exists(path));
}

void FilesTest::treatsMissingFileAsRemoved()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    Files files;
    QVERIFY(files.removeFile(directory.filePath(QStringLiteral("missing.tmp"))));
}

void FilesTest::refusesToRemoveDirectories()
{
    QTemporaryDir directory;
    QVERIFY(directory.isValid());

    Files files;
    QVERIFY(!files.removeFile(directory.path()));
    QVERIFY(!files.lastError().isEmpty());
}

QTEST_GUILESS_MAIN(FilesTest)
#include "tst_files.moc"
