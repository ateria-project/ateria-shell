import QtQuick
import QtQuick.Effects
import qs.src.design
import qs.src.design.components

// Port of end4's CookieQuote: the small quote pill shown under the cookie and
// pixel clocks.
Item {
    id: root

    property string text: ""
    property bool followClock: false
    property string clockFamily: Typography.family
    property bool pixelOffset: false

    implicitWidth: quoteBox.implicitWidth
    implicitHeight: quoteBox.implicitHeight

    // The pill is drawn by the shadow effect below, so it stays hidden as a
    // plain item. MultiEffect replaces Qt5Compat's DropShadow (one module and
    // one blur pipeline for the whole shell).
    Rectangle {
        id: quoteBox
        y: root.pixelOffset ? -26 : 0
        x: root.pixelOffset ? -20 : 0
        implicitWidth: quoteRow.implicitWidth + 8 * 2
        implicitHeight: quoteRow.implicitHeight + 4 * 2
        radius: Metrics.radiusMd
        color: Theme.colors.secondaryContainer
        visible: false

        Row {
            id: quoteRow
            anchors.centerIn: parent
            spacing: 4

            M3Icon {
                id: quoteIcon
                anchors.top: parent.top
                size: 22
                name: "format_quote"
                color: Theme.colors.onSecondaryContainer
            }

            M3Text {
                id: quoteStyledText
                horizontalAlignment: Text.AlignLeft
                text: root.text
                color: Theme.colors.onSecondaryContainer
                font.family: root.followClock ? root.clockFamily : Typography.family
                font.pixelSize: 17
                font.weight: Font.Normal
            }
        }
    }

    MultiEffect {
        anchors.fill: quoteBox
        source: quoteBox
        shadowEnabled: true
        shadowColor: Theme.colors.shadow
        shadowVerticalOffset: 2
        shadowBlur: 0.5
        shadowOpacity: 0.6
        autoPaddingEnabled: false
    }
}
