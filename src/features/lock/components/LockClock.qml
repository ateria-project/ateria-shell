pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.src.services.bar
import qs.src.design

/*
 * Material 3 expressive lock-screen clock.
 *
 * Ported from end4's PixelClock widget. Four overlapping glyph tiles are
 * punched out of each other so the digits read as one continuous word mark,
 * with a thin gap between each tile. Two palette roles alternate across the
 * tiles, and the colon uses the bold tint to anchor the composition.
 *
 * Each minute the old face slides away while the new face springs in, so the
 * digits change with the same expressive spatial motion as the rest of the
 * shell instead of snapping.
 *
 * Google Sans Flex v5.000 is bundled under the SIL Open Font License so the
 * glyphs keep the same heavy, expressive shape on every system. The bundled
 * file is subset to the clock's digits and colon. See
 * assets/fonts/GoogleSansFlex-OFL.txt.
 */
Item {
    id: root

    property real uiScale: 1

    property string shownHour: ""
    property string shownMinute: ""
    property string outgoingHour: ""
    property string outgoingMinute: ""
    property bool clockReady: false

    readonly property bool use12Hour: BarSettings.clockFormat === BarSettings.clockFormat12h

    function hourTextFor(value): string {
        const hours = value.getHours();
        const hour = root.use12Hour ? (hours % 12 === 0 ? 12 : hours % 12) : hours;
        return String(hour).padStart(2, "0");
    }

    function minuteTextFor(value): string {
        return String(value.getMinutes()).padStart(2, "0");
    }

    readonly property string clockFamily: expressiveFont.status === FontLoader.Ready ? expressiveFont.name : Typography.family

    readonly property color tintSoft: Theme.scheme.primaryContainer
    readonly property color tintBold: Theme.scheme.primary

    Accessible.role: Accessible.StaticText
    Accessible.name: qsTr("Time %1:%2").arg(root.shownHour).arg(root.shownMinute)

    implicitWidth: Math.round(420 * root.uiScale)
    implicitHeight: Math.round(150 * root.uiScale)

    function settleIncoming(): void {
        tickAnimation.stop();
        outgoingFace.visible = false;
        incomingFace.opacity = 1;
        incomingFace.scale = 1;
        incomingShift.y = 0;
    }

    function syncShown(): void {
        if (!root.clockReady)
            return;

        root.shownHour = root.hourTextFor(time.date);
        root.shownMinute = root.minuteTextFor(time.date);
        root.settleIncoming();
    }

    function beginTick(nextHour, nextMinute): void {
        if (nextHour === root.shownHour && nextMinute === root.shownMinute)
            return;

        // The first update only establishes the initial state.
        if (root.shownHour.length === 0) {
            root.shownHour = nextHour;
            root.shownMinute = nextMinute;
            return;
        }

        root.outgoingHour = root.shownHour;
        root.outgoingMinute = root.shownMinute;
        root.shownHour = nextHour;
        root.shownMinute = nextMinute;

        // The lockscreen may still exist while unlocked or while its intro is
        // fading in. Updating the displayed digits is enough in that case; no
        // need to run the tick animation offscreen.
        if (root.opacity <= 0 || Motion.reducedMotion) {
            root.settleIncoming();
            return;
        }

        tickAnimation.stop();
        outgoingFace.visible = true;
        outgoingFace.opacity = 1;
        outgoingShift.y = 0;
        incomingFace.opacity = 0;
        incomingFace.scale = 0.985;
        incomingShift.y = Math.round(6 * root.uiScale);
        tickAnimation.restart();
    }

    Component.onCompleted: {
        root.clockReady = true;
        root.syncShown();
    }

    onUse12HourChanged: root.syncShown()

    SystemClock {
        id: time

        precision: SystemClock.Minutes
    }

    // Bundled so the expressive glyphs render identically everywhere instead
    // of depending on a system-installed variable font.
    FontLoader {
        id: expressiveFont

        source: Qt.resolvedUrl("../../../../assets/fonts/GoogleSansFlex-Clock.ttf")
    }

    layer.enabled: true
    layer.smooth: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Theme.scheme.shadow
        shadowOpacity: 0.45
        shadowBlur: 1.0
        blurMax: 16
    }

    LockClockFace {
        id: incomingFace

        anchors.fill: parent
        hourText: root.shownHour
        minuteText: root.shownMinute
        fontFamily: root.clockFamily
        tintSoft: root.tintSoft
        tintBold: root.tintBold

        transform: Translate {
            id: incomingShift

            y: 0
        }
    }

    LockClockFace {
        id: outgoingFace

        anchors.fill: parent
        visible: false
        opacity: 0
        hourText: root.outgoingHour
        minuteText: root.outgoingMinute
        fontFamily: root.clockFamily
        tintSoft: root.tintSoft
        tintBold: root.tintBold

        transform: Translate {
            id: outgoingShift

            y: 0
        }
    }

    ParallelAnimation {
        id: tickAnimation

        NumberAnimation {
            target: outgoingFace
            property: "opacity"
            to: 0
            duration: Motion.scaledDuration(150)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.standardAccelerateCurve
        }

        NumberAnimation {
            target: outgoingShift
            property: "y"
            to: -Math.round(5 * root.uiScale)
            duration: Motion.scaledDuration(220)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.standardAccelerateCurve
        }

        SequentialAnimation {
            PauseAnimation {
                duration: Motion.scaledDuration(50)
            }

            NumberAnimation {
                target: incomingFace
                property: "opacity"
                to: 1
                duration: Motion.scaledDuration(220)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.expressiveDefaultEffectsCurve
            }
        }

        NumberAnimation {
            target: incomingFace
            property: "scale"
            to: 1
            duration: Motion.scaledDuration(400)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.expressiveDefaultSpatialCurve
        }

        NumberAnimation {
            target: incomingShift
            property: "y"
            to: 0
            duration: Motion.scaledDuration(400)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.expressiveDefaultSpatialCurve
        }

        onFinished: {
            outgoingFace.visible = false;
            incomingFace.opacity = 1;
            incomingFace.scale = 1;
            incomingShift.y = 0;
        }
    }

    Connections {
        target: time

        function onDateChanged(): void {
            // Compute the digits from the new date directly so the incoming
            // face updates in the same event, before a frame can be shown.
            root.beginTick(root.hourTextFor(time.date), root.minuteTextFor(time.date));
        }
    }
}
