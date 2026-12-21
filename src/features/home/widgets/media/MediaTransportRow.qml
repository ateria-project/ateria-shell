import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components
import qs.src.services.media
import "../../components"

// previous / play-pause / next row shared by every media widget layout. The
// per-layout sizes are passed in so each variant keeps end4's exact metrics.
RowLayout {
    id: root

    property int buttonSize: 28
    property int buttonIconSize: 16
    property int playIconSize: 22
    property int playPadding: 7
    property int controlSpacing: 4
    property color contentColor: Theme.colors.onPrimaryContainer
    property color playContainerColor: Theme.colors.primary
    property color playContentColor: Theme.colors.onPrimary

    spacing: root.controlSpacing

    M3IconButton {
        buttonSize: root.buttonSize
        iconSize: root.buttonIconSize
        iconName: "skip_previous"
        iconFilled: true
        style: M3Button.Text
        containerColor: "transparent"
        contentColor: root.contentColor
        enabled: MprisService.canGoPrevious
        accessibleLabel: qsTr("Previous track")
        onClicked: MprisService.previousTrack()
    }

    MaterialShapeIcon {
        wrappedShape: "Cookie12Sided"
        color: root.playContainerColor
        symbolColor: root.playContentColor
        symbolName: MprisService.isPlaying ? "pause" : "play_arrow"
        iconSize: root.playIconSize
        filled: true
        padding: root.playPadding

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: MprisService.togglePlayback()
        }
    }

    M3IconButton {
        buttonSize: root.buttonSize
        iconSize: root.buttonIconSize
        iconName: "skip_next"
        iconFilled: true
        style: M3Button.Text
        containerColor: "transparent"
        contentColor: root.contentColor
        enabled: MprisService.canGoNext
        accessibleLabel: qsTr("Next track")
        onClicked: MprisService.nextTrack()
    }
}
