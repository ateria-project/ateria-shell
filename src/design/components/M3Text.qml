import QtQuick
import qs.src.design

// Material 3 text. The family is assigned explicitly, like the original
// shell, so ported components that override font.pixelSize/weight keep the
// configured interface family instead of falling back to a system default.
Text {
    id: root

    property int role: Typography.BodyMedium
    property bool muted: false

    readonly property font roleFont: Typography.forRole(root.role)

    color: root.muted ? Theme.colors.onSurfaceVariant : Theme.colors.onSurface
    font.family: Typography.family
    font.pixelSize: root.roleFont.pixelSize
    font.weight: root.roleFont.weight
    renderType: Text.QtRendering
    textFormat: Text.PlainText
    wrapMode: Text.NoWrap
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
