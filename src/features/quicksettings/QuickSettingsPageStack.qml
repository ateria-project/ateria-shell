import QtQuick
import qs.src.design
import qs.src.design.components

// Quick Settings owns its horizontal page transition. Other surfaces use their
// own entrance transitions and must not inherit this page-slide behavior.
M3PageStack {
    id: root

    clip: true

    // Captured before a push/pop. Keeping this stable prevents the panel width
    // animation from retargeting the page slide while it is running.
    property real travelDistance: 0

    component PageSlide: Transition {
        id: pageSlide

        required property real fromX
        required property real toX

        NumberAnimation {
            property: "x"
            from: pageSlide.fromX
            to: pageSlide.toX
            duration: Motion.durationPageTransition
            easing.type: Motion.easingExpressiveSpatial
            easing.bezierCurve: Motion.expressiveGentleSpatialCurve
        }
    }

    pushEnter: PageSlide { fromX: root.travelDistance; toX: 0 }
    pushExit: PageSlide { fromX: 0; toX: -root.travelDistance }
    popEnter: PageSlide { fromX: -root.travelDistance; toX: 0 }
    popExit: PageSlide { fromX: 0; toX: root.travelDistance }
}
