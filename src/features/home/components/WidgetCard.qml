import QtQuick
import Quickshell.Widgets
import qs.src.design
import qs.src.services.home

// Shared card chrome for ported desktop widgets. "auto" follows the home
// screen background style (solid container or translucent tint), "solid"
// keeps this widget's own opaque container color, and "transparent" draws no
// background at all for image-like widgets. Content is clipped to the rounded
// outline in every mode.
ClippingRectangle {
    id: root

    property string backgroundMode: "auto" // auto | solid | transparent
    property color tint: Theme.colors.primaryContainer
    property real tintOpacity: 1
    property int cardRadius: 30

    readonly property bool followStyle: root.backgroundMode === "auto"
    readonly property color resolvedTint: root.followStyle && HomeService.translucentCards
        ? Theme.colors.surfaceContainerLow
        : root.tint
    readonly property real resolvedOpacity: root.followStyle && HomeService.translucentCards
        ? HomeService.cardOpacity * root.tintOpacity
        : root.tintOpacity

    radius: root.cardRadius
    color: root.backgroundMode === "transparent"
        ? "transparent"
        : Qt.rgba(root.resolvedTint.r, root.resolvedTint.g,
            root.resolvedTint.b, root.resolvedOpacity)
}
