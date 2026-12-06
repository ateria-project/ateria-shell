#include "fontregistry.h"

#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QLoggingCategory>
#include <QStringList>

Q_LOGGING_CATEGORY(logFontRegistry, "ateria.fonts", QtWarningMsg)

FontRegistry::FontRegistry(QObject *parent)
    : QObject(parent)
{
}

void FontRegistry::apply(const QString &uiFamily, const QString &emojiFamilies)
{
    const QString family = uiFamily.trimmed();
    QFont font = family.isEmpty()
        ? QFontDatabase::systemFont(QFontDatabase::GeneralFont)
        : QGuiApplication::font();

    if (!family.isEmpty()) {
        if (!QFontDatabase::hasFamily(family)) {
            qCWarning(logFontRegistry).noquote()
                << "Unknown interface font family:" << family
                << "- install Google Sans or choose an installed family in Settings";
        }

        font.setFamilies({family});
    }

    QGuiApplication::setFont(font);

#if QT_VERSION >= QT_VERSION_CHECK(6, 9, 0)
    // Emoji are handled by a dedicated application-level fallback in Qt. It
    // only applies to characters missing from the primary font, so the
    // normal interface font keeps precedence.
    QStringList families;
    const QStringList candidates = emojiFamilies.split(QLatin1Char(','), Qt::SkipEmptyParts);
    for (const QString &candidate : candidates) {
        const QString trimmed = candidate.trimmed();
        if (trimmed.isEmpty())
            continue;
        if (!QFontDatabase::hasFamily(trimmed)) {
            qCWarning(logFontRegistry).noquote() << "Unknown emoji font family:" << trimmed;
            continue;
        }

        families.append(trimmed);
    }

    QFontDatabase::setApplicationEmojiFontFamilies(families);
#else
    Q_UNUSED(emojiFamilies)
#endif
}
