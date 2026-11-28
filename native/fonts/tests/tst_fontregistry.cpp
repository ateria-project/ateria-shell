#include "fontregistry.h"

#include <QFontDatabase>
#include <QGuiApplication>
#include <QStringList>
#include <QTest>

class FontRegistryTest : public QObject
{
    Q_OBJECT

private slots:
    void appliesInterfaceFamily();
    void appliesKnownEmojiFamily();
    void clearsEmojiFamilies();
    void ignoresUnknownEmojiFamilies();
};

void FontRegistryTest::appliesInterfaceFamily()
{
    const QString family = QFontDatabase::systemFont(QFontDatabase::GeneralFont).family();
    QVERIFY(!family.isEmpty());

    FontRegistry registry;
    registry.apply(family, QString());

    QCOMPARE(QGuiApplication::font().families(), QStringList{family});
}

void FontRegistryTest::appliesKnownEmojiFamily()
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 9, 0)
    QString emojiFamily;
    const QStringList families = QFontDatabase::families();
    for (const QString &family : families) {
        if (family.contains(QStringLiteral("Emoji"), Qt::CaseInsensitive)) {
            emojiFamily = family;
            break;
        }
    }

    if (emojiFamily.isEmpty())
        QSKIP("No emoji font is installed");

    FontRegistry registry;
    registry.apply(QString(), emojiFamily);
    QCOMPARE(QFontDatabase::applicationEmojiFontFamilies(), QStringList{emojiFamily});
#else
    QSKIP("Application emoji font APIs require Qt 6.9 or newer");
#endif
}

void FontRegistryTest::clearsEmojiFamilies()
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 9, 0)
    FontRegistry registry;
    registry.apply(QString(), QString());
    QCOMPARE(QFontDatabase::applicationEmojiFontFamilies(), QStringList());
#else
    QSKIP("Application emoji font APIs require Qt 6.9 or newer");
#endif
}

void FontRegistryTest::ignoresUnknownEmojiFamilies()
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 9, 0)
    FontRegistry registry;
    registry.apply(QString(), QStringLiteral("Ateria Missing Emoji Font, Another Missing Emoji Font"));
    QCOMPARE(QFontDatabase::applicationEmojiFontFamilies(), QStringList());
#else
    QSKIP("Application emoji font APIs require Qt 6.9 or newer");
#endif
}

QTEST_MAIN(FontRegistryTest)

#include "tst_fontregistry.moc"
