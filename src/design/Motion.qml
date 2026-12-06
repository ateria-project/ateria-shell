pragma Singleton

import QtQuick
import qs.src.core.settings

// Motion tokens. The legacy names are kept as the canonical names because the
// ported expressive layouts and components use them directly. `reducedMotion`
// collapses durations to zero while keeping layout geometry intact.
QtObject {
    id: motion

    readonly property bool reducedMotion: SettingsStore.value("appearance", "reducedMotion") === true

    readonly property real fastSpatialSpring: 4.0
    readonly property real fastSpatialDamping: 0.2
    readonly property real fastSpatialMass: 1.0
    readonly property real fastSpatialEpsilon: 0.01

    readonly property int durationShort: reducedMotion ? 0 : 100
    readonly property int durationMedium: reducedMotion ? 0 : 200
    readonly property int durationNotification: reducedMotion ? 0 : 240
    readonly property int durationLong: reducedMotion ? 0 : 300
    readonly property int durationSpatialDefault: reducedMotion ? 0 : 380
    readonly property int durationPageTransition: reducedMotion ? 0 : 320
    readonly property int durationExpressiveFastSpatial: reducedMotion ? 0 : 350
    readonly property int durationExpressiveSlowSpatial: reducedMotion ? 0 : 450
    readonly property int durationExpressiveDefaultEffects: reducedMotion ? 0 : 200
    readonly property int durationExpressiveSlowEffects: reducedMotion ? 0 : 300

    // Current names used by the rewritten components.
    readonly property int durationSpatial: durationSpatialDefault
    readonly property int durationPage: durationPageTransition

    function scaledDuration(milliseconds: int): int {
        return reducedMotion ? 0 : milliseconds;
    }

    function scaled(milliseconds: int): int {
        return motion.scaledDuration(milliseconds);
    }

    readonly property int easingStandard: Easing.BezierSpline
    readonly property list<real> standardCurve: [0.2, 0.0, 0.0, 1.0, 1.0, 1.0]
    readonly property int easingStandardDecelerate: Easing.BezierSpline
    readonly property var standardDecelerateCurve: [0, 0, 0, 1, 1, 1]
    readonly property int easingStandardAccelerate: Easing.BezierSpline
    readonly property list<real> standardAccelerateCurve: [0.3, 0.0, 1.0, 1.0, 1.0, 1.0]

    readonly property int easingEmphasized: Easing.BezierSpline
    readonly property list<real> emphasizedCurve: [0.05, 0.0, 0.133333, 0.06, 0.166666, 0.4, 0.208333, 0.82, 0.25, 1.0, 1.0, 1.0]
    readonly property int easingEmphasizedDecelerate: Easing.BezierSpline
    readonly property list<real> emphasizedDecelerateCurve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]
    readonly property int easingEmphasizedAccelerate: Easing.BezierSpline
    readonly property list<real> emphasizedAccelerateCurve: [0.3, 0.0, 0.8, 0.15, 1.0, 1.0]
    readonly property int easingExpressiveSpatial: Easing.BezierSpline
    readonly property list<real> expressiveDefaultSpatialCurve: [0.38, 1.21, 0.22, 1.0, 1.0, 1.0]
    readonly property list<real> expressiveGentleSpatialCurve: [0.38, 1.14, 0.22, 1.0, 1.0, 1.0]
    readonly property int easingExpressiveFastSpatial: Easing.BezierSpline
    readonly property list<real> expressiveFastSpatialCurve: [0.42, 1.67, 0.21, 0.9, 1.0, 1.0]
    readonly property int easingExpressiveDefaultEffects: Easing.BezierSpline
    readonly property list<real> expressiveDefaultEffectsCurve: [0.34, 0.8, 0.34, 1.0, 1.0, 1.0]
    readonly property int easingExpressiveSlowEffects: Easing.BezierSpline
    readonly property list<real> expressiveSlowEffectsCurve: [0.34, 0.88, 0.34, 1.0, 1.0, 1.0]

    // Current aliases used by the rewritten components.
    readonly property int easingDecelerate: easingEmphasizedDecelerate
    readonly property var decelerateCurve: emphasizedDecelerateCurve
    readonly property int easingAccelerate: easingEmphasizedAccelerate
    readonly property var accelerateCurve: emphasizedAccelerateCurve
    readonly property int easingExpressive: easingExpressiveSpatial
    readonly property var expressiveCurve: expressiveDefaultSpatialCurve
    readonly property real spring: fastSpatialSpring
    readonly property real springDamping: fastSpatialDamping
    readonly property real springMass: fastSpatialMass
    readonly property real springEpsilon: fastSpatialEpsilon
}
