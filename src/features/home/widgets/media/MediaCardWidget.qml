pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components
import qs.src.services.media
import "../../components"

// Port of end4-pC's media widget (modules/ii/background/widgets/media).
// end4 switched between five fixed card sizes through a resize handle; the
// grid cell now decides, so the compact (artwork only), row, bar and stacked
// detailed compositions are selected from the available width and height.
// end4's cover-art download process and lyrics panel are omitted: the shell
// has no lyrics service, and Qt loads MprisService.artworkUrl directly.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null

    readonly property int cardRadius: 30

    readonly property bool available: MprisService.available
    readonly property bool playing: MprisService.isPlaying
    readonly property string artistText: root.available ? MprisService.artist : qsTr("Play")
    readonly property string titleText: root.available ? MprisService.title : qsTr("Something")
    readonly property string artworkSource: root.normalizeArtworkUrl(MprisService.artworkUrl)

    // end4's reference card metrics. The widget fills the cell now, so these
    // only drive the icon proportions that were derived from a 120px card.
    readonly property real referenceCardHeight: 120
    readonly property real buttonSize: 34
    readonly property real buttonIconSize: 18

    // end4 computes this but never renders it; kept for parity.
    readonly property real mediaProgress: {
        const position = MprisService.position;
        const length = MprisService.length;
        return length > 0 ? Math.max(0, Math.min(1, position / length)) : 0;
    }

    // Same idea as the CalendarWidget port: the cell size picks the layout.
    // `compact` keeps the artwork-only card for small cells, `short` picks the
    // single-row compositions and `wide` decides between the row and the bar.
    readonly property bool compact: root.width < 260 && root.height < 240
    readonly property bool short: root.height < 240
    readonly property bool wide: root.width >= 500

    function normalizeArtworkUrl(url): string {
        const value = String(url ?? "");
        if (value.length === 0)
            return "";
        if (value.startsWith("data:") || value.startsWith("file:/"))
            return value;
        if (value.startsWith("/"))
            return "file://" + value;
        return value;
    }

    WidgetCard {
        id: card

        anchors.fill: parent
        cardRadius: root.cardRadius

        Loader {
            anchors.fill: parent
            sourceComponent: root.compact
                ? compactContent
                : root.short
                    ? (root.wide ? barContent : rowContent)
                    : stackContent
        }

        // 1x1: cover art only, transport overlaid at the bottom.
        Component {
            id: compactContent

            Item {
                MediaArtwork {
                    anchors.fill: parent
                    source: root.artworkSource
                    topLeftRadius: root.cardRadius
                    topRightRadius: root.cardRadius
                    bottomLeftRadius: root.cardRadius
                    bottomRightRadius: root.cardRadius
                    iconSize: root.referenceCardHeight / 3
                    iconColor: Theme.colors.onSecondaryContainer
                    gradientOverlay: true
                }

                MediaTransportRow {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottomMargin: 10
                    visible: root.available

                    buttonSize: 26
                    buttonIconSize: 16
                    playIconSize: 18
                    playPadding: 6
                    controlSpacing: 4
                    contentColor: Theme.colors.primary
                }
            }
        }

        // 1x2: artwork on the left, track info and controls beside it.
        Component {
            id: rowContent

            RowLayout {
                anchors.fill: parent
                spacing: 0

                MediaArtwork {
                    Layout.fillHeight: true
                    Layout.preferredWidth: Math.min(root.height, root.width * 0.435)
                    topLeftRadius: root.cardRadius
                    bottomLeftRadius: root.cardRadius
                    source: root.artworkSource
                    iconSize: root.referenceCardHeight / 3
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.leftMargin: 14
                    Layout.rightMargin: 12
                    Layout.topMargin: 12
                    Layout.bottomMargin: 10
                    spacing: 4

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        M3Text {
                            Layout.fillWidth: true
                            text: root.artistText
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            color: Theme.colors.onPrimaryContainer
                            elide: Text.ElideRight
                        }

                        M3Text {
                            Layout.fillWidth: true
                            text: root.titleText
                            font.pixelSize: 12
                            color: Theme.colors.onPrimaryContainer
                            opacity: 0.6
                            elide: Text.ElideRight
                        }
                    }

                    Item { Layout.fillHeight: true }

                    MediaTransportRow {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter

                        buttonSize: 28
                        playIconSize: root.buttonIconSize + 4
                        playPadding: 7
                        controlSpacing: 4
                    }
                }
            }
        }

        // 1x3: wide bar with the controls in a pill on the right.
        Component {
            id: barContent

            Item {
                MediaArtwork {
                    id: barArt

                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Math.min(root.height, root.width * 0.4)
                    topLeftRadius: root.cardRadius
                    bottomLeftRadius: root.cardRadius
                    source: root.artworkSource
                    iconSize: root.referenceCardHeight / 3
                }

                ColumnLayout {
                    anchors.left: barArt.right
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 16
                    anchors.rightMargin: 14
                    spacing: -10

                    Item { Layout.fillHeight: true }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        M3Text {
                            Layout.fillWidth: true
                            text: root.artistText
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            color: Theme.colors.onPrimaryContainer
                            elide: Text.ElideRight
                        }

                        M3Text {
                            Layout.fillWidth: true
                            text: root.titleText
                            font.pixelSize: 15
                            color: Theme.colors.onPrimaryContainer
                            opacity: 0.65
                            elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        id: controlsPill

                        Layout.alignment: Qt.AlignRight
                        implicitWidth: controlsRow.implicitWidth + 10
                        implicitHeight: root.buttonSize + 8
                        radius: height / 2
                        // ColorUtils.transparentize(colOnPrimaryContainer, 0.9)
                        color: Qt.rgba(Theme.colors.onPrimaryContainer.r,
                            Theme.colors.onPrimaryContainer.g,
                            Theme.colors.onPrimaryContainer.b, 0.1)

                        MediaTransportRow {
                            id: controlsRow

                            anchors.centerIn: parent
                            buttonSize: root.buttonSize
                            buttonIconSize: root.buttonIconSize
                            playIconSize: root.buttonIconSize + 12
                            playPadding: 8
                            controlSpacing: 2
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }

        // 2x2: large artwork above the track info and controls.
        Component {
            id: stackContent

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                MediaArtwork {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    topLeftRadius: root.cardRadius
                    topRightRadius: root.cardRadius
                    source: root.artworkSource
                    iconSize: root.referenceCardHeight / 2.5
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 14
                    Layout.rightMargin: 14
                    Layout.topMargin: 10
                    spacing: 2

                    M3Text {
                        Layout.fillWidth: true
                        text: root.artistText
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        color: Theme.colors.onPrimaryContainer
                        elide: Text.ElideRight
                    }

                    M3Text {
                        Layout.fillWidth: true
                        text: root.titleText
                        font.pixelSize: 15
                        color: Theme.colors.onPrimaryContainer
                        opacity: 0.65
                        elide: Text.ElideRight
                    }
                }

                MediaTransportRow {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    Layout.bottomMargin: 12

                    buttonSize: 28
                    playIconSize: root.buttonIconSize + 6
                    playPadding: 8
                    controlSpacing: 6
                }
            }
        }
    }
}
