pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.src.design
import "ClockConfig.js" as ClockConfig
import "ClockFormat.js" as ClockFormat

// Port of end4's CookieClock: the shaped analog dial with minute marks, hands,
// a stacked time column and date indicators. The dial keeps end4's 230 px
// design and scales every part with the cell, so proportions stay identical.
Item {
    id: root

    property date now: new Date()
    property var config: ({})

    readonly property string timeFormat: ClockConfig.text(root.config, "timeFormat", "hh:mm")
    readonly property bool secondPrecision: ClockConfig.bool(root.config, "secondPrecision", false)
    readonly property int sides: ClockConfig.number(root.config, "cookieSides", 14)
    readonly property string dialStyle: ClockConfig.text(root.config, "cookieDialStyle", "full")
    readonly property string hourHandStyle: ClockConfig.text(root.config, "cookieHourHandStyle", "fill")
    readonly property string minuteHandStyle: ClockConfig.text(root.config, "cookieMinuteHandStyle", "medium")
    readonly property string secondHandStyle: ClockConfig.text(root.config, "cookieSecondHandStyle", "dot")
    readonly property string dateStyle: ClockConfig.text(root.config, "cookieDateStyle", "bubble")
    readonly property bool timeIndicators: ClockConfig.bool(root.config, "cookieTimeIndicators", true)
    readonly property bool hourMarks: ClockConfig.bool(root.config, "cookieHourMarks", false)
    readonly property bool constantlyRotate: ClockConfig.bool(root.config, "cookieConstantlyRotate", false)
    readonly property bool useSineCookie: ClockConfig.bool(root.config, "cookieUseSineCookie", false)
    readonly property bool shadowEnabled: ClockConfig.bool(root.config, "shadow", true)
    readonly property bool quoteEnabled: ClockConfig.bool(root.config, "quoteEnable", false)
    readonly property string quoteText: root.quoteEnabled ? ClockConfig.text(root.config, "quoteText", "") : ""
    readonly property bool quoteFollowClock: ClockConfig.bool(root.config, "quoteFollowClock", false)

    readonly property bool quoteVisible: root.quoteText.length > 0 && root.height > 150
    readonly property real quoteSpace: root.quoteVisible ? 44 : 0
    readonly property real dialSize: Math.max(48,
        Math.min(root.width, Math.max(48, root.height - root.quoteSpace)) - 4)
    readonly property real dialScale: root.dialSize / 230

    readonly property var clockNumbers: ClockFormat.timeParts(root.now, root.timeFormat)
    readonly property int clockHour: parseInt(root.clockNumbers[0] ?? "0") % 12
    readonly property int clockMinute: root.now.getMinutes()
    readonly property int clockSecond: root.now.getSeconds()

    readonly property color colShadow: Theme.colors.shadow
    readonly property color colBackground: Theme.colors.primaryContainer
    readonly property real backgroundLuminance: 0.299 * root.colBackground.r
        + 0.587 * root.colBackground.g + 0.114 * root.colBackground.b
    // Anything drawn on the cookie must contrast with it on its own, not rely
    // on a drop shadow: the palette can put "on" roles close to the container.
    readonly property color contrastOnBackground: root.backgroundLuminance < 0.5
        ? Qt.rgba(1, 1, 1, 1)
        : Qt.rgba(0, 0, 0, 1)
    readonly property color hourMarkColor: Qt.rgba(root.contrastOnBackground.r,
        root.contrastOnBackground.g, root.contrastOnBackground.b,
        root.backgroundLuminance < 0.5 ? 0.65 : 0.55)
    readonly property color colOnBackground: root.mix(Theme.colors.secondary, Theme.colors.primaryContainer, 0.15)
    // Blend the wallpaper-derived primary hue into the dial text while
    // forcing a lightness that contrasts with the cookie - the same idea as
    // end4's colorWithLightness() for adaptive text on the desktop.
    readonly property color colBackgroundInfo: {
        const base = Theme.colors.primary;
        return Qt.hsla(base.hslHue, base.hslSaturation,
            root.backgroundLuminance < 0.5 ? 0.82 : 0.18, 0.7);
    }
    readonly property color colHourHand: Theme.colors.primary
    readonly property color colMinuteHand: Theme.colors.tertiary
    readonly property color colSecondHand: Theme.colors.primary

    function mix(color1, color2, percentage) {
        return Qt.rgba(percentage * color1.r + (1 - percentage) * color2.r,
            percentage * color1.g + (1 - percentage) * color2.g,
            percentage * color1.b + (1 - percentage) * color2.b,
            percentage * color1.a + (1 - percentage) * color2.a);
    }

    Column {
        anchors.centerIn: parent
        spacing: 10

        Item {
            id: dial
            width: root.dialSize
            height: root.dialSize

            // The cookie outline slowly spins when asked to.
            Item {
                id: cookieContainer
                anchors.fill: parent

                RotationAnimation on rotation {
                    running: root.constantlyRotate
                    duration: 30000
                    easing.type: Easing.Linear
                    loops: Animation.Infinite
                    from: 360
                    to: 0
                }

                Item {
                    id: cookieShapes
                    anchors.fill: parent
                    // A layer effect keeps the source item visible, so the
                    // Loader can swap the cookie shape at runtime and the
                    // texture still updates (an invisible MultiEffect source
                    // went stale when the shape changed).
                    layer.enabled: root.shadowEnabled
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: root.colShadow
                        shadowBlur: 0.5
                        shadowOpacity: 0.7
                        autoPaddingEnabled: false
                    }

                    Loader {
                        anchors.fill: parent
                        z: 0
                        active: root.useSineCookie
                        visible: active
                        sourceComponent: ClockSineCookie {
                            implicitSize: root.dialSize
                            sides: root.sides
                            color: root.colBackground
                        }
                    }

                    Loader {
                        anchors.fill: parent
                        z: 0
                        active: !root.useSineCookie
                        visible: active
                        sourceComponent: ClockCookieShape {
                            sides: root.sides
                            color: root.colBackground
                        }
                    }
                }
            }

            // Hour / minute numbers, dots or lines.
            MinuteMarks {
                anchors.fill: parent
                color: root.colOnBackground
                style: root.dialStyle
                dateStyle: root.dateStyle
                scaleFactor: root.dialScale
            }

            // Inner hour marks.
            Loader {
                anchors.centerIn: parent
                active: root.hourMarks
                visible: active
                sourceComponent: HourMarks {
                    implicitSize: 135 * root.dialScale
                    scaleFactor: root.dialScale
                    color: root.colOnBackground
                    // end4 mixes two adaptive colors here; in this theme that
                    // mix lands on the cookie color itself. Pick a neutral
                    // tick that contrasts with the cookie whatever the palette.
                    colOnBackground: root.hourMarkColor
                }
            }

            // Number column in the middle.
            Loader {
                anchors.centerIn: parent
                active: root.timeIndicators
                visible: active
                sourceComponent: TimeColumn {
                    clockNumbers: root.clockNumbers
                    color: root.colBackgroundInfo
                    hourMarksEnabled: root.hourMarks
                    scaleFactor: root.dialScale
                }
            }

            // Minute hand.
            Loader {
                anchors.fill: parent
                z: 1
                active: root.minuteHandStyle !== "hide"
                visible: active
                sourceComponent: MinuteHand {
                    scaleFactor: root.dialScale
                    clockMinute: root.clockMinute
                    style: root.minuteHandStyle
                    color: root.colMinuteHand
                }
            }

            // Hour hand.
            Loader {
                anchors.fill: parent
                z: root.hourHandStyle === "hollow" ? 0 : 2
                active: root.hourHandStyle !== "hide"
                visible: active
                sourceComponent: HourHand {
                    scaleFactor: root.dialScale
                    clockHour: root.clockHour
                    clockMinute: root.clockMinute
                    style: root.hourHandStyle
                    color: root.colHourHand
                }
            }

            // Second hand.
            Loader {
                anchors.fill: parent
                z: root.secondHandStyle === "line" ? 2 : 3
                active: root.secondPrecision && root.secondHandStyle !== "hide"
                visible: active
                sourceComponent: SecondHand {
                    scaleFactor: root.dialScale
                    clockSecond: root.clockSecond
                    style: root.secondHandStyle
                    color: root.colSecondHand
                    smoothRotation: root.constantlyRotate
                }
            }

            // Center dot.
            Loader {
                anchors.centerIn: parent
                z: 4
                active: root.minuteHandStyle !== "bold"
                visible: active
                sourceComponent: Rectangle {
                    color: root.minuteHandStyle === "medium" ? root.colBackground : root.colMinuteHand
                    implicitWidth: 6 * root.dialScale
                    implicitHeight: implicitWidth
                    radius: width / 2
                }
            }

            // Date.
            Loader {
                anchors.fill: parent
                active: root.dateStyle !== "hide"
                visible: active
                sourceComponent: DateIndicator {
                    style: root.dateStyle
                    color: root.colBackgroundInfo
                    scaleFactor: root.dialScale
                    now: root.now
                    secondPrecision: root.secondPrecision
                }
            }
        }

        CookieQuote {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.quoteVisible
            text: root.quoteText
            followClock: root.quoteFollowClock
            clockFamily: ClockConfig.text(root.config, "digitalFontFamily", Typography.family)
        }
    }
}
