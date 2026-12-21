pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.src.design

/*
 * Mirrored desktop audio bars. Low frequencies sit at the centre and the
 * spectrum widens towards both screen edges. The bars take their color from
 * the wallpaper's bottom strip through the frosted fill, so they always match
 * the actual image instead of the generated shell palette.
 */
Item {
    id: root

    property var values: []
    property bool active: true
    // Scales the bars without changing the glass strip or wallpaper fill.
    property real barHeightScale: 1
    property int collapseDuration: Motion.scaledDuration(300)
    property Item blurSource: null
    property rect blurSourceRect: Qt.rect(root.x, root.y + root.height - root.stripHeight, root.width, root.stripHeight)
    property bool hideBlurSource: false
    property bool blurSourceLive: false
    property bool blurEnabled: true
    property real blurAmount: 0.5
    property real glassOpacity: 0.85
    property real barFillRatio: 0.65
    property real screenHeight: root.height
    property real barHeightRatio: 0.14
    property real centerGap: 0
    property real rounding: Metrics.radiusSm

    // While active this mirrors the live spectrum. When the visualizer is
    // dismissed the last frame is kept so the bars can fall away naturally.
    property var displayValues: []
    property real collapseProgress: 0
    property bool collapsing: false

    readonly property int barCount: root.displayValues.length
    readonly property bool blurSourceIsVideo: root.blurSource ? root.blurSource.isVideo === true : false

    readonly property real sideWidth: root.width * (1 - root.centerGap) / 2
    readonly property real slotWidth: root.barCount > 0 ? root.sideWidth / root.barCount : 0
    readonly property real barWidth: Math.max(1, root.slotWidth * root.barFillRatio)
    readonly property real barInset: (root.slotWidth - root.barWidth) / 2
    readonly property real capRadius: Math.min(root.rounding, root.barWidth / 2)
    readonly property real maximumBarHeight: (root.screenHeight > 0 ? root.screenHeight : root.height) * root.barHeightRatio
    readonly property bool hasFill: root.blurEnabled && root.blurSource !== null
    readonly property bool hasSignal: {
        const count = root.displayValues.length;
        for (let i = 0; i < count; ++i) {
            if (Number(root.displayValues[i] ?? 0) > 0.001)
                return true;
        }
        return false;
    }
    // Small headroom above the tallest bar keeps the wallpaper blur from
    // sampling past the texture edge.
    readonly property real fillPadding: 16
    readonly property real stripHeight: root.maximumBarHeight + root.fillPadding

    onValuesChanged: {
        if (root.active)
            root.displayValues = root.values;
    }

    onHasSignalChanged: {
        if (root.hasSignal)
            root.scheduleBlurRefresh();
        else
            staticBlurRefreshTimer.stop();
    }

    function refreshFill(): void {
        const effect = blurEffect.item;
        if (effect && effect.source)
            effect.source.scheduleUpdate();
    }

    function scheduleBlurRefresh(): void {
        if (!root.visible || !root.blurEnabled || root.blurSource === null || !root.hasSignal)
            return;
        if (root.blurSourceIsVideo)
            return;
        staticBlurRefreshTimer.restart();
    }

    onActiveChanged: {
        if (root.active) {
            collapseAnim.stop();
            root.collapsing = false;
            root.collapseProgress = 0;
            root.displayValues = root.values;
        } else {
            root.collapsing = true;
            collapseAnim.restart();
        }
    }

    NumberAnimation {
        id: collapseAnim

        target: root
        property: "collapseProgress"
        from: 0
        to: 1
        duration: root.collapseDuration
        easing.type: Easing.OutCubic
        onFinished: {
            if (root.active) {
                root.collapsing = false;
                return;
            }

            // Drop the frozen frame after the pointer event that triggered the
            // dismissal has fully unwound. Destroying delegates mid-release can
            // destabilise Qt's scene graph.
            Qt.callLater(() => {
                if (root.active)
                    return;
                root.collapsing = false;
                root.displayValues = [];
            });
        }
    }

    // The blurred bottom strip of the wallpaper is the bar fill itself. The
    // bars therefore inherit the exact colors behind them, and the frosted
    // blur keeps the texture calm enough to read as a solid material.
    Loader {
        id: blurEffect

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: root.stripHeight
        z: 1
        active: root.visible && root.blurEnabled && root.blurSource !== null

        sourceComponent: MultiEffect {
            anchors.fill: parent

            source: ShaderEffectSource {
                sourceItem: root.blurSource
                sourceRect: root.blurSourceRect
                hideSource: root.hideBlurSource
                textureSize: Qt.size(Math.max(1, Math.round(root.width * 0.4)),
                    Math.max(1, Math.round(root.stripHeight * 0.4)))
                live: root.blurSourceLive
                smooth: true
            }
            maskSource: barLayer
            maskEnabled: true
            blurEnabled: true
            blur: root.blurAmount
            blurMax: 18
            brightness: 0.1
            opacity: root.glassOpacity
            autoPaddingEnabled: false
        }
    }

    Timer {
        id: blurRefreshTimer

        // Video wallpapers move underneath the bars, so refresh the cached
        // texture at 15 Hz. Static images use the one-shot refresh below.
        interval: 66
        repeat: true
        running: root.visible && root.blurEnabled && root.blurSource !== null
            && root.hasSignal && root.blurSourceIsVideo

        onTriggered: root.refreshFill()
    }

    Timer {
        id: staticBlurRefreshTimer

        // Coalesce source/size/signal changes into one texture update.
        interval: 0
        repeat: false
        onTriggered: root.refreshFill()
    }

    onBlurSourceChanged: root.scheduleBlurRefresh()
    onBlurSourceRectChanged: root.scheduleBlurRefresh()
    onBlurEnabledChanged: root.scheduleBlurRefresh()
    onVisibleChanged: root.scheduleBlurRefresh()
    onBlurSourceIsVideoChanged: root.scheduleBlurRefresh()

    Item {
        id: barLayer

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: root.stripHeight
        layer.enabled: root.visible && root.hasFill
        layer.textureSize: Qt.size(Math.max(1, Math.round(root.width * 0.4)),
            Math.max(1, Math.round(root.stripHeight * 0.4)))
        z: 0

        Repeater {
            model: root.barCount * 2

            delegate: Rectangle {
                id: bar

                required property int index

                readonly property bool rightSide: bar.index >= root.barCount
                readonly property int sideIndex: bar.index % root.barCount
                readonly property int valueIndex: bar.rightSide ? bar.sideIndex : root.barCount - bar.sideIndex - 1
                readonly property real value: Math.max(0, Math.min(1, Number(root.displayValues[bar.valueIndex] ?? 0)))

                x: (bar.rightSide ? root.width - root.sideWidth + bar.sideIndex * root.slotWidth : bar.sideIndex * root.slotWidth) + root.barInset
                width: root.barWidth
                height: Math.max(0, (bar.value - root.collapseProgress) * root.maximumBarHeight * root.barHeightScale)
                y: barLayer.height - bar.height
                color: root.hasFill ? "white" : Qt.rgba(1, 1, 1, 0.3)
                topLeftRadius: root.capRadius
                topRightRadius: root.capRadius
                bottomLeftRadius: 0
                bottomRightRadius: 0
            }
        }
    }
}
