pragma Singleton

import QtQuick
import Ateria.Fonts
import qs.src.core.settings

// Applies the configured interface and emoji fonts through the native font
// registry, and re-applies when the typography settings change.
QtObject {
    id: root

    readonly property string family: SettingsStore.value("typography", "family") ?? "Google Sans"
    readonly property string emojiFamily: SettingsStore.value("typography", "emojiFamily") ?? "Noto Color Emoji"

    function initialize() {
        root.apply();
    }

    function apply() {
        FontRegistry.apply(root.family, root.emojiFamily);
    }

    property Connections settingsConnections: Connections {
        target: SettingsStore
        function onValueChanged(namespace, key) {
            if (namespace === "typography")
                root.apply();
        }
    }
}
