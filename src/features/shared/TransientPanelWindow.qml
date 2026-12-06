pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.src.services.bar

// Stable host for a transient layer-shell surface. `open` is requested state;
// `mounted` is actual window/content lifetime. Motion attaches to the
// transitionRequested signal without changing the hosted component.
PanelWindow {
    id: root

    property bool open: false
    property var targetScreen: null
    property var fallbackScreen: null
    property bool transitionsEnabled: false
    property var interactiveMask: null

    readonly property bool mounted: surfaceLifecycle.mounted
    readonly property bool interactive: surfaceLifecycle.interactive
    readonly property int phase: surfaceLifecycle.phase
    readonly property bool entering: surfaceLifecycle.entering
    readonly property bool exiting: surfaceLifecycle.exiting
    readonly property int transitionGeneration: surfaceLifecycle.generation
    readonly property real surfaceWidth: root.width > 0
        ? root.width : (root.screen ? root.screen.width : 0)
    readonly property real surfaceHeight: root.height > 0
        ? root.height : (root.screen ? root.screen.height : 0)
    readonly property bool opensFromBottom: BarSettings.barAtBottom
    readonly property int panelEdgeMargin: 6
    readonly property int panelSlideOverlap: 5

    function panelY(contentHeight, topMargin): real {
        const top = Number(topMargin);
        const margin = root.opensFromBottom
            ? root.panelEdgeMargin
            : (isFinite(top) && top >= 0 ? top : root.panelEdgeMargin);
        if (!root.opensFromBottom)
            return margin;
        return root.surfaceHeight - Math.max(0, Number(contentHeight) || 0)
            - root.panelEdgeMargin;
    }

    function verticalSlideOffset(contentHeight, topMargin): real {
        const top = Number(topMargin);
        const margin = root.opensFromBottom
            ? root.panelEdgeMargin
            : (isFinite(top) && top >= 0 ? top : root.panelEdgeMargin);
        const travel = Math.max(0, Number(contentHeight) || 0)
            + margin + root.panelSlideOverlap;
        return root.opensFromBottom ? travel : -travel;
    }

    signal transitionRequested(bool entering, int generation)
    signal fullyOpened()
    signal fullyClosed()

    screen: root.targetScreen ?? root.fallbackScreen
    visible: root.mounted
    mask: root.interactive ? root.interactiveMask : emptyInputRegion

    function completeTransition(generation: int) {
        surfaceLifecycle.completeTransition(generation);
    }

    Region {
        id: emptyInputRegion
    }

    SurfaceLifecycle {
        id: surfaceLifecycle

        requested: root.open
        transitionsEnabled: root.transitionsEnabled
        onTransitionRequested: (entering, generation) => root.transitionRequested(entering, generation)
        onBecameShown: root.fullyOpened()
        onBecameHidden: root.fullyClosed()
    }
}
