pragma Singleton

import QtQuick
import qs.src.core.settings

// Material 3 type scale. Components consume a role; features should not set
// font.pixelSize directly.
QtObject {
    id: typography

    enum Role {
        DisplayLarge,
        DisplayMedium,
        DisplaySmall,
        HeadlineLarge,
        HeadlineMedium,
        HeadlineSmall,
        TitleLarge,
        TitleMedium,
        TitleSmall,
        BodyLarge,
        BodyMedium,
        BodySmall,
        LabelLarge,
        LabelMedium,
        LabelSmall
    }

    readonly property string family: SettingsStore.value("typography", "family") ?? "Google Sans"
    readonly property string displayFamily: SettingsStore.value("typography", "displayFamily") ?? "Google Sans Display"
    readonly property string monoFamily: SettingsStore.value("typography", "monoFamily") ?? "Google Sans Code"
    readonly property string emojiFamily: SettingsStore.value("typography", "emojiFamily") ?? "Noto Color Emoji"

    readonly property font displayLarge: Qt.font({ family: typography.displayFamily, pixelSize: 57, weight: Font.Normal, lineHeight: 64 })
    readonly property font displayMedium: Qt.font({ family: typography.displayFamily, pixelSize: 45, weight: Font.Normal, lineHeight: 52 })
    readonly property font displaySmall: Qt.font({ family: typography.displayFamily, pixelSize: 36, weight: Font.Normal, lineHeight: 44 })

    readonly property font headlineLarge: Qt.font({ family: typography.displayFamily, pixelSize: 32, weight: Font.Normal, lineHeight: 40 })
    readonly property font headlineMedium: Qt.font({ family: typography.displayFamily, pixelSize: 28, weight: Font.Normal, lineHeight: 36 })
    readonly property font headlineSmall: Qt.font({ family: typography.displayFamily, pixelSize: 24, weight: Font.Normal, lineHeight: 32 })

    readonly property font titleLarge: Qt.font({ family: typography.family, pixelSize: 22, weight: Font.Medium, lineHeight: 28 })
    readonly property font titleMedium: Qt.font({ family: typography.family, pixelSize: 16, weight: Font.Medium, lineHeight: 24 })
    readonly property font titleSmall: Qt.font({ family: typography.family, pixelSize: 14, weight: Font.Medium, lineHeight: 20 })

    readonly property font bodyLarge: Qt.font({ family: typography.family, pixelSize: 16, weight: Font.Normal, lineHeight: 24 })
    readonly property font bodyMedium: Qt.font({ family: typography.family, pixelSize: 14, weight: Font.Normal, lineHeight: 20 })
    readonly property font bodySmall: Qt.font({ family: typography.family, pixelSize: 12, weight: Font.Normal, lineHeight: 16 })

    readonly property font labelLarge: Qt.font({ family: typography.family, pixelSize: 14, weight: Font.Medium, lineHeight: 20 })
    readonly property font labelMedium: Qt.font({ family: typography.family, pixelSize: 12, weight: Font.Medium, lineHeight: 16 })
    readonly property font labelSmall: Qt.font({ family: typography.family, pixelSize: 11, weight: Font.Medium, lineHeight: 16 })

    function forRole(role: int): font {
        switch (role) {
        case Typography.DisplayLarge: return typography.displayLarge;
        case Typography.DisplayMedium: return typography.displayMedium;
        case Typography.DisplaySmall: return typography.displaySmall;
        case Typography.HeadlineLarge: return typography.headlineLarge;
        case Typography.HeadlineMedium: return typography.headlineMedium;
        case Typography.HeadlineSmall: return typography.headlineSmall;
        case Typography.TitleLarge: return typography.titleLarge;
        case Typography.TitleMedium: return typography.titleMedium;
        case Typography.TitleSmall: return typography.titleSmall;
        case Typography.BodyLarge: return typography.bodyLarge;
        case Typography.BodySmall: return typography.bodySmall;
        case Typography.LabelLarge: return typography.labelLarge;
        case Typography.LabelMedium: return typography.labelMedium;
        case Typography.LabelSmall: return typography.labelSmall;
        default: return typography.bodyMedium;
        }
    }
}
