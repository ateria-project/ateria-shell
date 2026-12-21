pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.src.design
import "ClockConfig.js" as ClockConfig
import "ClockFormat.js" as ClockFormat

// Port of end4's PixelClock: four overlapping glyph tiles whose fringes are
// punched out so neighbours stack cleanly. The design is 276x264 (vertical) or
// 420x150 (horizontal) and is uniformly scaled into the cell; orientation
// follows the cell aspect unless configured.
Item {
    id: root

    property date now: new Date()
    property var config: ({})

    readonly property string timeFormat: ClockConfig.text(root.config, "timeFormat", "hh:mm")
    readonly property string orientation: ClockConfig.text(root.config, "pixelOrientation", "auto")
    readonly property bool isVertical: root.orientation === "vertical"
        || (root.orientation !== "horizontal" && root.height > root.width)
    readonly property bool shadowEnabled: ClockConfig.bool(root.config, "shadow", true)
    readonly property bool quoteEnabled: ClockConfig.bool(root.config, "quoteEnable", false)
    readonly property string quoteText: root.quoteEnabled ? ClockConfig.text(root.config, "quoteText", "") : ""
    readonly property bool quoteFollowClock: ClockConfig.bool(root.config, "quoteFollowClock", false)
    readonly property bool quoteVisible: root.quoteText.length > 0 && root.height > 150
    readonly property real quoteSpace: root.quoteVisible ? 44 : 0

    readonly property real designWidth: root.isVertical ? 276 : 420
    readonly property real designHeight: root.isVertical ? 264 : 150
    readonly property real stageScale: Math.max(0.05, Math.min(root.width / root.designWidth,
        Math.max(1, root.height - root.quoteSpace) / root.designHeight))

    readonly property var digitGlyphs: ClockFormat.digits(root.now, root.timeFormat)
    readonly property string glyphTopLeft: root.digitGlyphs[0]
    readonly property string glyphTopRight: root.digitGlyphs[1]
    readonly property string glyphBottomLeft: root.digitGlyphs[2]
    readonly property string glyphBottomRight: root.digitGlyphs[3]

    readonly property color tintSoft: Theme.colors.primaryContainer
    readonly property color tintBold: Theme.colors.primary

    readonly property real fringeSize: root.isVertical ? stage.width * 0.026 : stage.height * 0.03
    readonly property real tileW: root.isVertical ? stage.width * 0.66 : stage.width * 0.327
    readonly property real tileH: root.isVertical ? stage.height * 0.66 : stage.height * 0.9
    readonly property real glyphSize: root.isVertical ? stage.height * 0.66 : stage.height * 0.85

    readonly property real pos0X: 0
    readonly property real pos1X: root.isVertical ? stage.width * 0.30 : stage.width * 0.163
    readonly property real pos2X: root.isVertical ? 0 : stage.width * 0.50
    readonly property real pos3X: root.isVertical ? stage.width * 0.30 : stage.width * 0.653

    readonly property real pos0Y: root.isVertical ? stage.height * -0.04 : stage.height * 0.05
    readonly property real pos1Y: root.isVertical ? stage.height * -0.04 : stage.height * 0.05
    readonly property real pos2Y: root.isVertical ? stage.height * 0.42 : stage.height * 0.05
    readonly property real pos3Y: root.isVertical ? stage.height * 0.42 : stage.height * 0.05

    readonly property real colonX: root.pos1X + root.tileW + (root.pos2X - (root.pos1X + root.tileW)) / 2 - stage.width * 0.03
    readonly property real colonDotSize: stage.height * 0.2
    readonly property real colonGap: stage.height * 0.04

    function ringSamples(count, radius) {
        let points = [{ dx: 0, dy: 0 }];
        for (let index = 0; index < count; index++) {
            const angle = (index / count) * Math.PI * 2;
            points.push({ dx: Math.cos(angle) * radius, dy: Math.sin(angle) * radius });
        }
        return points;
    }

    Column {
        anchors.centerIn: parent
        spacing: 10

        Item {
            id: stage
            width: root.designWidth * root.stageScale
            height: root.designHeight * root.stageScale

            Item {
                id: glyphStage
                anchors.fill: parent
                // Drawn by the MultiEffect below (source + shadow).
                visible: false

                Item {
                    id: tileAFace
                    anchors.fill: parent
                    visible: false

                    PixelGlyph {
                        x: root.pos0X
                        y: root.pos0Y
                        text: root.glyphTopLeft
                        color: root.tintSoft
                        glyphWidth: root.tileW
                        glyphHeight: root.tileH
                        glyphSize: root.glyphSize
                    }
                }

                Item {
                    id: tileAPunch
                    anchors.fill: parent

                    Repeater {
                        model: root.ringSamples(16, root.fringeSize)

                        Item {
                            id: punchA
                            required property var modelData
                            anchors.fill: parent

                            PixelGlyph { x: root.pos1X + punchA.modelData.dx; y: root.pos1Y + punchA.modelData.dy; text: root.glyphTopRight; color: "black"; glyphWidth: root.tileW; glyphHeight: root.tileH; glyphSize: root.glyphSize }
                            PixelGlyph { x: root.pos2X + punchA.modelData.dx; y: root.pos2Y + punchA.modelData.dy; text: root.glyphBottomLeft; color: "black"; glyphWidth: root.tileW; glyphHeight: root.tileH; glyphSize: root.glyphSize }
                            PixelGlyph { x: root.pos3X + punchA.modelData.dx; y: root.pos3Y + punchA.modelData.dy; text: root.glyphBottomRight; color: "black"; glyphWidth: root.tileW; glyphHeight: root.tileH; glyphSize: root.glyphSize }
                        }
                    }
                }

                ShaderEffectSource {
                    id: punchASource
                    sourceItem: tileAPunch
                    hideSource: true
                }

                MultiEffect {
                    id: shapeA
                    anchors.fill: parent
                    source: tileAFace
                    maskEnabled: true
                    maskSource: punchASource
                    maskInverted: true
                    // Softened threshold keeps the punched overlap edges clean.
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                    z: 0
                }

                Item {
                    id: tileBFace
                    anchors.fill: parent
                    visible: false

                    PixelGlyph {
                        x: root.pos1X
                        y: root.pos1Y
                        text: root.glyphTopRight
                        color: root.tintBold
                        glyphWidth: root.tileW
                        glyphHeight: root.tileH
                        glyphSize: root.glyphSize
                    }
                }

                Item {
                    id: tileBPunch
                    anchors.fill: parent

                    Repeater {
                        model: root.ringSamples(16, root.fringeSize)

                        Item {
                            id: punchB
                            required property var modelData
                            anchors.fill: parent

                            PixelGlyph { x: root.pos2X + punchB.modelData.dx; y: root.pos2Y + punchB.modelData.dy; text: root.glyphBottomLeft; color: "black"; glyphWidth: root.tileW; glyphHeight: root.tileH; glyphSize: root.glyphSize }
                            PixelGlyph { x: root.pos3X + punchB.modelData.dx; y: root.pos3Y + punchB.modelData.dy; text: root.glyphBottomRight; color: "black"; glyphWidth: root.tileW; glyphHeight: root.tileH; glyphSize: root.glyphSize }
                        }
                    }
                }

                ShaderEffectSource {
                    id: punchBSource
                    sourceItem: tileBPunch
                    hideSource: true
                }

                MultiEffect {
                    id: shapeB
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

                    PixelGlyph {
                        x: root.pos2X
                        y: root.pos2Y
                        text: root.glyphBottomLeft
                        color: root.tintBold
                        glyphWidth: root.tileW
                        glyphHeight: root.tileH
                        glyphSize: root.glyphSize
                    }
                }

                Item {
                    id: tileCPunch
                    anchors.fill: parent

                    Repeater {
                        model: root.ringSamples(16, root.fringeSize)

                        Item {
                            id: punchC
                            required property var modelData
                            anchors.fill: parent

                            PixelGlyph { x: root.pos3X + punchC.modelData.dx; y: root.pos3Y + punchC.modelData.dy; text: root.glyphBottomRight; color: "black"; glyphWidth: root.tileW; glyphHeight: root.tileH; glyphSize: root.glyphSize }
                        }
                    }
                }

                ShaderEffectSource {
                    id: punchCSource
                    sourceItem: tileCPunch
                    hideSource: true
                }

                MultiEffect {
                    id: shapeC
                    anchors.fill: parent
                    source: tileCFace
                    maskEnabled: true
                    maskSource: punchCSource
                    maskInverted: true
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                    z: 2
                }

                PixelGlyph {
                    id: tileDPlain
                    x: root.pos3X
                    y: root.pos3Y
                    text: root.glyphBottomRight
                    color: root.tintSoft
                    z: 3
                    glyphWidth: root.tileW
                    glyphHeight: root.tileH
                    glyphSize: root.glyphSize
                }

                Column {
                    visible: !root.isVertical
                    x: root.colonX
                    y: root.pos0Y + root.tileH / 2 - height / 2
                    spacing: root.colonGap
                    z: 4

                    Rectangle {
                        width: root.colonDotSize
                        height: root.colonDotSize
                        radius: width / 2
                        color: root.tintBold
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    Rectangle {
                        width: root.colonDotSize
                        height: root.colonDotSize
                        radius: width / 2
                        color: root.tintBold
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }
            }

            MultiEffect {
                anchors.fill: glyphStage
                source: glyphStage
                shadowEnabled: root.shadowEnabled
                shadowColor: Theme.colors.shadow
                shadowBlur: 0.7
                shadowHorizontalOffset: 5
                shadowVerticalOffset: 6
                shadowOpacity: 0.6
                autoPaddingEnabled: false
            }
        }

        CookieQuote {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.quoteVisible
            text: root.quoteText
            followClock: root.quoteFollowClock
            clockFamily: ClockConfig.text(root.config, "digitalFontFamily", Typography.family)
            pixelOffset: true
        }
    }
}
