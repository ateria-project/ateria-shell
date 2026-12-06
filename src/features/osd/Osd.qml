pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.src.features.shared
import qs.src.design.components
import qs.src.services.osd
import qs.src.design

// Bottom-center, click-through feedback for volume, mute and brightness. The
// layer surface never takes keyboard focus and uses an empty input region, so
// it cannot interrupt the application underneath it.
TransientPanelWindow {
    id: root

    readonly property int cardWidth: 260
    readonly property int cardPadding: Metrics.spacingSm
    readonly property int cardHeight: sliderControl.implicitHeight + root.cardPadding * 2
    readonly property int bottomMargin: Metrics.spacingXl * 7

    open: OsdService.visible
    fallbackScreen: OsdService.targetScreen
    transitionsEnabled: true
    implicitWidth: root.cardWidth
    implicitHeight: root.cardHeight
    color: "transparent"
    WlrLayershell.exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "ateria-shell-osd"
    interactiveMask: Region {}
    onTransitionRequested: (entering, generation) => osdTransition.transition(entering, generation)

    anchors {
        bottom: true
    }

    margins {
        bottom: root.bottomMargin
    }

    PresentationLayer {
        id: osdPresentation

        anchors.fill: parent

        M3Panel {
            anchors.fill: parent
            radius: height / 2
            color: Theme.scheme.surfaceContainerHigh

            M3Slider {
                id: sliderControl

                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    leftMargin: root.cardPadding
                    rightMargin: root.cardPadding
                }
                from: 0
                to: 1
                value: OsdService.value
                iconName: OsdService.iconName
                trackHeight: height
                focusPolicy: Qt.NoFocus
                hoverEnabled: false
                wheelEnabled: false

                Accessible.name: OsdService.title
                Accessible.description: OsdService.valueText
            }
        }
    }

    ScaleFadeTransition {
        id: osdTransition

        target: osdPresentation
        hiddenScale: 0.94
        hiddenOffsetY: 16
        onTransitionFinished: generation => root.completeTransition(generation)
    }
}
