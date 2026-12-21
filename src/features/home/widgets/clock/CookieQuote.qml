import QtQuick
import Qt5Compat.GraphicalEffects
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

    DropShadow {
        source: quoteBox
        anchors.fill: quoteBox
        horizontalOffset: 0
        verticalOffset: 2
        radius: 12
        samples: radius * 2 + 1
        color: Theme.colors.shadow
        transparentBorder: true
    }

    Rectangle {
        id: quoteBox
        y: root.pixelOffset ? -26 : 0
        x: root.pixelOffset ? -20 : 0
        implicitWidth: quoteRow.implicitWidth + 8 * 2
        implicitHeight: quoteRow.implicitHeight + 4 * 2
        radius: Metrics.radiusMd
        color: Theme.colors.secondaryContainer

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
}
