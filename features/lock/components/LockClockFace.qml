pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

/*
 * A single rendered state of the expressive pixel clock.
 *
 * LockClock keeps two of these alive during a tick: the outgoing face fades
 * and slides away while the incoming face springs in. Keeping the faces
 * separate means the punched tile masks always stay aligned with their digits.
 *
 * The masks use a softened alpha threshold because MultiEffect's default hard
 * threshold aliases the edges of the punched overlap.
 */
Item {
    id: root

    property string hourText: "00"
    property string minuteText: "00"
    property string fontFamily: ""
    property color tintSoft: "#000000"
    property color tintBold: "#ffffff"

    transformOrigin: Item.Center

    readonly property string glyphTopLeft: root.hourText.charAt(0) || "0"
    readonly property string glyphTopRight: root.hourText.charAt(1) || "0"
    readonly property string glyphBottomLeft: root.minuteText.charAt(0) || "0"
    readonly property string glyphBottomRight: root.minuteText.charAt(1) || "0"

    readonly property real fringeSize: root.height * 0.03
    readonly property real tileW: root.width * 0.327
    readonly property real tileH: root.height * 0.9
    readonly property real glyphSize: root.height * 0.85

    readonly property real pos0X: 0
    readonly property real pos1X: root.width * 0.163
    readonly property real pos2X: root.width * 0.50
    readonly property real pos3X: root.width * 0.653

    readonly property real pos0Y: root.height * 0.05
    readonly property real pos1Y: root.height * 0.05
    readonly property real pos2Y: root.height * 0.05
    readonly property real pos3Y: root.height * 0.05

    readonly property real colonX: root.pos1X + root.tileW + (root.pos2X - (root.pos1X + root.tileW)) / 2 - root.width * 0.03
    readonly property real colonDotSize: root.height * 0.2
    readonly property real colonGap: root.height * 0.04

    function ringSamples(count, radius): var {
        let pts = [{
                dx: 0,
                dy: 0
            }];
        for (let i = 0; i < count; i++) {
            const angle = (i / count) * Math.PI * 2;
            pts.push({
                    dx: Math.cos(angle) * radius,
                    dy: Math.sin(angle) * radius
                });
        }
        return pts;
    }

    readonly property var fringeSamples: root.ringSamples(16, root.fringeSize)

    component GlyphTile: Text {
        width: root.tileW
        height: root.tileH
        renderType: Text.CurveRendering
        textFormat: Text.PlainText
        font {
            family: root.fontFamily
            weight: 1000
            bold: true
            pixelSize: root.glyphSize
            variableAxes: ({
                    "wght": 1000
                })
        }
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    Item {
        id: tileAFace

        anchors.fill: parent
        visible: false

        GlyphTile {
            x: root.pos0X
            y: root.pos0Y
            text: root.glyphTopLeft
            color: root.tintSoft
        }
    }

    Item {
        id: tileAPunch

        anchors.fill: parent
        visible: false

        Repeater {
            model: root.fringeSamples

            Item {
                id: punchA

                required property var modelData
                anchors.fill: parent

                GlyphTile {
                    x: root.pos1X + punchA.modelData.dx
                    y: root.pos1Y + punchA.modelData.dy
                    text: root.glyphTopRight
                    color: "black"
                }

                GlyphTile {
                    x: root.pos2X + punchA.modelData.dx
                    y: root.pos2Y + punchA.modelData.dy
                    text: root.glyphBottomLeft
                    color: "black"
                }

                GlyphTile {
                    x: root.pos3X + punchA.modelData.dx
                    y: root.pos3Y + punchA.modelData.dy
                    text: root.glyphBottomRight
                    color: "black"
                }
            }
        }
    }

    ShaderEffectSource {
        id: punchASource

        sourceItem: tileAPunch
        hideSource: true
    }

    MultiEffect {
        anchors.fill: parent
        source: tileAFace
        maskEnabled: true
        maskSource: punchASource
        maskInverted: true
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        z: 0
    }

    Item {
        id: tileBFace

        anchors.fill: parent
        visible: false

        GlyphTile {
            x: root.pos1X
            y: root.pos1Y
            text: root.glyphTopRight
            color: root.tintBold
        }
    }

    Item {
        id: tileBPunch

        anchors.fill: parent
        visible: false

        Repeater {
            model: root.fringeSamples

            Item {
                id: punchB

                required property var modelData
                anchors.fill: parent

                GlyphTile {
                    x: root.pos2X + punchB.modelData.dx
                    y: root.pos2Y + punchB.modelData.dy
                    text: root.glyphBottomLeft
                    color: "black"
                }

                GlyphTile {
                    x: root.pos3X + punchB.modelData.dx
                    y: root.pos3Y + punchB.modelData.dy
                    text: root.glyphBottomRight
                    color: "black"
                }
            }
        }
    }

    ShaderEffectSource {
        id: punchBSource

        sourceItem: tileBPunch
        hideSource: true
    }

    MultiEffect {
        anchors.fill: parent
        source: tileBFace
        maskEnabled: true
        maskSource: punchBSource
        maskInverted: true
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        z: 1
    }

    Item {
        id: tileCFace

        anchors.fill: parent
        visible: false

        GlyphTile {
            x: root.pos2X
            y: root.pos2Y
            text: root.glyphBottomLeft
            color: root.tintBold
        }
    }

    Item {
        id: tileCPunch

        anchors.fill: parent
        visible: false

        Repeater {
            model: root.fringeSamples

            Item {
                id: punchC

                required property var modelData
                anchors.fill: parent

                GlyphTile {
                    x: root.pos3X + punchC.modelData.dx
                    y: root.pos3Y + punchC.modelData.dy
                    text: root.glyphBottomRight
                    color: "black"
                }
            }
        }
    }

    ShaderEffectSource {
        id: punchCSource

        sourceItem: tileCPunch
        hideSource: true
    }

    MultiEffect {
        anchors.fill: parent
        source: tileCFace
        maskEnabled: true
        maskSource: punchCSource
        maskInverted: true
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        z: 2
    }

    GlyphTile {
        id: tileDPlain

        x: root.pos3X
        y: root.pos3Y
        text: root.glyphBottomRight
        color: root.tintSoft
        z: 3
    }

    Column {
        x: root.colonX
        y: root.pos0Y + root.tileH / 2 - height / 2
        spacing: root.colonGap
        z: 4

        Rectangle {
            width: root.colonDotSize
            height: root.colonDotSize
            radius: width / 2
            antialiasing: true
            color: root.tintBold
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Rectangle {
            width: root.colonDotSize
            height: root.colonDotSize
            radius: width / 2
            antialiasing: true
            color: root.tintBold
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }
}
