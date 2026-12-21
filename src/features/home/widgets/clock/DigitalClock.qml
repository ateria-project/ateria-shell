pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.src.design
import "ClockConfig.js" as ClockConfig
import "ClockFormat.js" as ClockFormat

// Port of end4's DigitalClock. The fixed 90 px display type is reduced to
// whatever the grid cell can hold while keeping the source's 90 px design
// ratios for the date, quote and line offsets.
Item {
    id: root

    property date now: new Date()
    property var config: ({})
    property color colText: Theme.colors.onSurface
    property int textHorizontalAlignment: Text.AlignHCenter
    property bool vertical: false

    readonly property string timeFormat: ClockConfig.text(root.config, "timeFormat", "hh:mm")
    readonly property string dateFormat: ClockConfig.text(root.config, "dateFormat", "ddd, dd/MM")
    readonly property bool showDate: ClockConfig.bool(root.config, "showDate", true)
    readonly property bool animateChange: ClockConfig.bool(root.config, "animateChange", true)
    readonly property bool quoteEnabled: ClockConfig.bool(root.config, "quoteEnable", false)
    readonly property string quoteText: root.quoteEnabled
        ? ClockConfig.text(root.config, "quoteText", "")
        : ""
    readonly property real configuredSize: ClockConfig.number(root.config, "digitalFontSize", 90)
    readonly property real configuredWeight: ClockConfig.number(root.config, "digitalFontWeight", 350)
    readonly property string configuredFamily: ClockConfig.text(root.config, "digitalFontFamily", Typography.family)
    readonly property real configuredWidth: ClockConfig.number(root.config, "digitalFontWidth", 100)
    readonly property real configuredRoundness: ClockConfig.number(root.config, "digitalFontRoundness", 0)

    readonly property var timeDigits: ClockFormat.timeParts(root.now, root.timeFormat)
    readonly property string timeText: Qt.locale().toString(root.now, root.timeFormat)

    readonly property real widthLimit: {
        if (root.vertical)
            return Math.max(1, root.width) / 1.3;
        const count = Math.max(4, root.timeText.length);
        return Math.max(1, root.width) / (count * 0.62);
    }
    readonly property real heightLimit: {
        if (root.vertical)
            return Math.max(1, root.height) / 3.2;
        const extra = root.showDate ? 1.25 : 0.4;
        return Math.max(1, root.height) / (1 + extra);
    }
    readonly property real fontSize: Math.max(14,
        Math.min(root.configuredSize, root.widthLimit, root.heightLimit))
    readonly property real textScale: root.fontSize / 90

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width
        spacing: 4

        // Time
        ClockText {
            Layout.fillWidth: true
            text: root.vertical ? root.timeDigits[0] : root.timeText
            color: root.colText
            horizontalAlignment: Text.AlignHCenter
            animateChange: root.animateChange
            font.pixelSize: root.fontSize
            font.weight: root.configuredWeight
            font.family: root.configuredFamily
            font.variableAxes: ({
                    "wdth": root.configuredWidth,
                    "ROND": root.configuredRoundness
                })
        }

        Loader {
            Layout.fillWidth: true
            Layout.topMargin: -root.fontSize * 0.44
            active: root.vertical
            visible: active
            sourceComponent: ClockText {
                text: root.timeDigits[1] ?? ""
                color: root.colText
                horizontalAlignment: root.textHorizontalAlignment
                animateChange: root.animateChange
                font.pixelSize: root.fontSize
                font.weight: root.configuredWeight
                font.family: root.configuredFamily
                font.variableAxes: ({
                        "wdth": root.configuredWidth,
                        "ROND": root.configuredRoundness
                    })
            }
        }

        // Date
        ClockText {
            Layout.fillWidth: true
            Layout.topMargin: -root.fontSize * 0.22
            visible: root.showDate
            text: Qt.locale().toString(root.now, root.dateFormat)
            color: root.colText
            horizontalAlignment: root.textHorizontalAlignment
            animateChange: false
            font.pixelSize: Math.max(10, 20 * root.textScale)
            font.weight: 350
        }

        // Quote
        ClockText {
            Layout.fillWidth: true
            visible: root.quoteText.length > 0
            text: root.quoteText
            color: root.colText
            horizontalAlignment: root.textHorizontalAlignment
            animateChange: false
            font.pixelSize: Math.max(9, 16 * root.textScale)
            font.weight: 350
        }
    }
}
