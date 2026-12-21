pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.src.design
import qs.src.design.components

// Artwork block for the ported media widget. Mirrors end4's masked
// StyledImage: the image is clipped to an arbitrarily rounded rectangle,
// fades in when it becomes ready, and falls back to a music note while there
// is no usable cover. Loading is left to Qt's image provider so remote and
// file URLs both work without end4's download process.
//
// The rounded clip is ClippingRectangle's border shader rather than a masked
// offscreen layer: same corners, no extra mask texture or Qt5 effects module.
Item {
    id: root

    property string source: ""
    property real topLeftRadius: 0
    property real topRightRadius: 0
    property real bottomLeftRadius: 0
    property real bottomRightRadius: 0
    property real iconSize: 40
    property color iconColor: Theme.colors.onSecondaryContainer
    property color backgroundColor: Theme.colors.surfaceContainerLow
    property bool gradientOverlay: false

    ClippingRectangle {
        anchors.fill: parent
        color: root.backgroundColor
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius

        Image {
            id: artwork

            anchors.fill: parent
            source: root.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            antialiasing: true
            // One texture pixel per screen pixel: the widget is laid out at
            // its final size, so a 2x decode only wasted memory.
            sourceSize.width: Math.max(1, Math.ceil(width))
            sourceSize.height: Math.max(1, Math.ceil(height))
            opacity: status === Image.Ready ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 400
                    easing.type: Motion.easingEmphasizedDecelerate
                    easing.bezierCurve: Motion.emphasizedDecelerateCurve
                }
            }
        }

        M3Icon {
            anchors.centerIn: parent
            name: "music_note"
            filled: true
            size: root.iconSize
            color: root.iconColor
            visible: artwork.status !== Image.Ready
        }

        // end4's bottom scrim: GradientStops built with
        // ColorUtils.transparentize("#000000", 0.85 / 0.1).
        Rectangle {
            anchors.fill: parent
            visible: root.gradientOverlay
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Qt.rgba(0, 0, 0, 0.15) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.9) }
            }
        }
    }
}
