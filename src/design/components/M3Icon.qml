import QtQuick
import qs.src.design

// Material Symbols icon. `name` is the ligature name.
Text {
    id: root

    property string name: ""
    property int size: Metrics.iconMd
    property bool filled: false
    property real weight: 400
    property real grade: 0
    property real opticalSize: root.size

    text: root.name
    textFormat: Text.PlainText
    renderType: root.filled ? Text.CurveRendering : Text.QtRendering
    color: Theme.colors.onSurface
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    maximumLineCount: 1
    wrapMode: Text.NoWrap
    font.family: "Material Symbols Outlined"
    font.pixelSize: root.size
    font.features: ({ "liga": 1 })
    font.variableAxes: ({
        "FILL": root.filled ? 1 : 0,
        "wght": Math.max(100, Math.min(700, root.weight)),
        "GRAD": Math.max(-50, Math.min(200, root.grade)),
        "opsz": Math.max(20, Math.min(48, root.opticalSize))
    })
}
