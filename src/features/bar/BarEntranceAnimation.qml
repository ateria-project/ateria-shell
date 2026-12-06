import QtQuick
import qs.src.design

// Slides one bar element back to its resting position after an optional delay.
SequentialAnimation {
    id: root

    required property var slideTarget
    property int delay: 0
    property int slideDuration: Motion.durationMedium

    PauseAnimation {
        duration: root.delay
    }

    NumberAnimation {
        target: root.slideTarget
        property: "y"
        to: 0
        duration: root.slideDuration
        easing.type: Motion.easingEmphasizedDecelerate
        easing.bezierCurve: Motion.emphasizedDecelerateCurve
    }
}
