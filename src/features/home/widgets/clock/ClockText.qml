import QtQuick
import qs.src.design
import qs.src.design.components

// Port of end4's ClockText: expressive text with a raised shadow and an
// optional slide/fade when the time digits change.
M3Text {
    id: root

    property bool animateChange: false
    property real animationDistanceY: 6
    property real textOffsetY: 0

    font.family: Typography.displayFamily
    font.pixelSize: 20
    font.weight: 350
    color: Theme.colors.onSurface
    verticalAlignment: Text.AlignVCenter
    // end4's StyledText renders natively; Text.Raised/Sunken only work with
    // the native renderer.
    renderType: Text.NativeRendering
    style: Text.Raised
    styleColor: Theme.colors.shadow

    transform: Translate {
        y: root.textOffsetY
    }

    // Port of StyledText's animateChange sequence: 150 ms out with InSine,
    // 150 ms back with OutSine, 6 px vertical travel.
    Behavior on text {
        enabled: root.animateChange

        SequentialAnimation {
            alwaysRunToEnd: true

            ParallelAnimation {
                NumberAnimation {
                    target: root
                    property: "opacity"
                    to: 0
                    duration: 150
                    easing.type: Easing.InSine
                }
                NumberAnimation {
                    target: root
                    property: "textOffsetY"
                    to: -root.animationDistanceY
                    duration: 150
                    easing.type: Easing.InSine
                }
            }

            PropertyAction {}

            PropertyAction {
                target: root
                property: "textOffsetY"
                value: root.animationDistanceY
            }

            ParallelAnimation {
                NumberAnimation {
                    target: root
                    property: "opacity"
                    to: 1
                    duration: 150
                    easing.type: Easing.OutSine
                }
                NumberAnimation {
                    target: root
                    property: "textOffsetY"
                    to: 0
                    duration: 150
                    easing.type: Easing.OutSine
                }
            }
        }
    }
}
