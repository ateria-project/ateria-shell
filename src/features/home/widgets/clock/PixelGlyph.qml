import QtQuick
import qs.src.design
import qs.src.design.components

// Port of end4's PixelClock GlyphTile: one oversized digit cell.
M3Text {
    id: root

    property real glyphWidth: 0
    property real glyphHeight: 0
    property real glyphSize: 0

    width: glyphWidth
    height: glyphHeight
    renderType: Text.CurveRendering
    font.family: Typography.family
    font.weight: 1000
    font.bold: true
    font.pixelSize: glyphSize
    font.variableAxes: ({ "wght": 1000 })
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
    wrapMode: Text.NoWrap
    elide: Text.ElideNone
}
