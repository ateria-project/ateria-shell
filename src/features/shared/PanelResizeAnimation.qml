import QtQuick
import qs.src.design

NumberAnimation {
    duration: Motion.durationPageTransition
    easing.type: Motion.easingExpressiveSpatial
    easing.bezierCurve: Motion.expressiveGentleSpatialCurve
}
