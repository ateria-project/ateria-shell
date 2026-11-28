pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property string family: TypographySettings.family
    readonly property string monoFamily: TypographySettings.monoFamily
    readonly property string emojiFamily: TypographySettings.emojiFamily
}
