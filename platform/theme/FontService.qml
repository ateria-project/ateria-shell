import QtQuick
import Ateria.Fonts
import qs.theme

QtObject {
    id: root

    function apply(): void {
        FontRegistry.apply(Typography.family, Typography.emojiFamily);
    }

    Component.onCompleted: root.apply()

    readonly property Connections typographyConnections: Connections {
        target: Typography

        function onFamilyChanged() {
            root.apply();
        }

        function onEmojiFamilyChanged() {
            root.apply();
        }
    }
}
