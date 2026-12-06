pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.src.design.components
import qs.src.services.session
import qs.src.design

/*
 * Caelestia-inspired credential pill.
 *
 * The field collapses to a quiet prompt and expands as soon as text arrives.
 * Every character becomes a small organic shape that springs in, and the
 * trailing button turns into a filled send affordance once there is something
 * to submit. Authentication state reuses the same row instead of swapping the
 * whole layout.
 */
Rectangle {
    id: root

    property real uiScale: 1
    property real centerWidth: 360

    readonly property string buffer: LockService.passwordBuffer
    readonly property bool authenticating: LockService.authenticating
    readonly property bool success: LockService.unlocking
    readonly property bool hasError: LockService.errorMessage.length > 0
    readonly property bool revealPassword: LockService.revealPassword
    readonly property bool hovered: hoverHandler.hovered
    readonly property real fieldHeight: Math.max(46, Math.round(55 * root.uiScale))
    readonly property real dotSize: Math.max(6, Math.round(8 * root.uiScale))
    readonly property real dotSpacing: Math.round(root.dotSize * 0.55)
    readonly property real dotAdvance: Math.round(root.dotSize * 1.55) + root.dotSpacing
    // Grows only slightly while typing, so the pill stays visually calm.
    readonly property real expandedWidth: Math.min(root.centerWidth, Math.round(360 * root.uiScale))
    readonly property real collapsedWidth: Math.min(root.expandedWidth, Math.round(305 * root.uiScale))
    readonly property string statusText: {
        if (root.success)
            return qsTr("Unlocked");
        if (LockService.retryPending)
            return qsTr("Securing…");
        if (LockService.acquiring)
            return qsTr("Locking…");
        if (LockService.authenticating)
            return qsTr("Verifying…");
        if (root.hasError)
            return root.compactError;
        return qsTr("Enter your password");
    }
    // Keep the compact pill readable by showing only the first sentence of a
    // longer PAM message. The full message is still available to accessibility
    // tools through the field description.
    readonly property string compactError: {
        const message = LockService.errorMessage;
        const stop = message.indexOf(". ");
        return stop > 0 ? message.slice(0, stop) : message;
    }

    implicitWidth: root.buffer.length > 0 ? root.expandedWidth : root.collapsedWidth
    implicitHeight: root.fieldHeight
    radius: root.fieldHeight / 2
    color: root.hovered || root.activeFocus
        ? Qt.rgba(Theme.scheme.surfaceContainerHighest.r,
                  Theme.scheme.surfaceContainerHighest.g,
                  Theme.scheme.surfaceContainerHighest.b, 0.96)
        : Qt.rgba(Theme.scheme.surfaceContainerHighest.r,
                  Theme.scheme.surfaceContainerHighest.g,
                  Theme.scheme.surfaceContainerHighest.b, 0.86)
    border.width: 1
    border.color: root.success
        ? Qt.rgba(Theme.scheme.primary.r, Theme.scheme.primary.g, Theme.scheme.primary.b, 0.82)
        : root.hasError
            ? Qt.rgba(Theme.scheme.error.r, Theme.scheme.error.g, Theme.scheme.error.b, 0.65)
            : root.activeFocus
                ? Qt.rgba(Theme.scheme.primary.r, Theme.scheme.primary.g, Theme.scheme.primary.b, 0.55)
                : Qt.rgba(Theme.scheme.outlineVariant.r, Theme.scheme.outlineVariant.g, Theme.scheme.outlineVariant.b, 0.30)
    focus: true
    activeFocusOnTab: true
    Accessible.role: Accessible.EditableText
    Accessible.name: qsTr("Password")
    Accessible.description: root.hasError
        ? LockService.errorMessage
        : qsTr("Enter your password to unlock the session")

    transform: Translate {
        id: shakeTranslate

        x: 0
    }

    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion

        NumberAnimation {
            duration: Motion.durationExpressiveFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.expressiveGentleSpatialCurve
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: Motion.durationMedium
        }
    }

    Behavior on border.color {
        ColorAnimation {
            duration: Motion.durationMedium
        }
    }

    onBufferChanged: {
        if (root.buffer.length === 0)
            LockService.revealPassword = false;
    }

    HoverHandler {
        id: hoverHandler

        cursorShape: Qt.IBeamCursor
    }

    TapHandler {
        onTapped: root.forceActiveFocus()
    }

    Keys.onPressed: event => {
        if (!LockService.promptEnabled) {
            event.accepted = true;
            return;
        }

        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.submit();
            event.accepted = true;
            return;
        }

        if (event.key === Qt.Key_Backspace) {
            LockService.backspace();
            event.accepted = true;
            return;
        }

        if (event.key === Qt.Key_Escape) {
            LockService.clearBuffer();
            event.accepted = true;
            return;
        }

        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_U) {
            LockService.clearBuffer();
            event.accepted = true;
            return;
        }

        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;

        // Ignore control characters; printable input is appended to the
        // shared, masked password buffer.
        if (event.text.length > 0 && !/[\x00-\x1F\x7F-\x9F]/.test(event.text)) {
            LockService.appendInput(event.text);
            event.accepted = true;
        }
    }

    function submit(): void {
        if (!LockService.promptEnabled)
            return;

        LockService.submitBuffer();
    }

    Row {
        anchors {
            fill: parent
            margins: Math.round(5 * root.uiScale)
        }
        spacing: Math.round(9 * root.uiScale)

        Item {
            id: iconWrapper

            width: parent.height
            height: parent.height

            M3Icon {
                anchors.centerIn: parent
                visible: !LockService.authenticating
                name: root.success ? "check_circle" : (root.revealPassword ? "visibility" : "lock")
                size: Math.round(20 * root.uiScale)
                color: root.success
                    ? Theme.scheme.primary
                    : root.hasError
                        ? Theme.scheme.error
                        : root.activeFocus ? Theme.scheme.onSurface : Theme.scheme.onSurfaceVariant
                filled: root.success || root.revealPassword
                opticalSize: 24
            }

            M3ProgressRing {
                anchors.centerIn: parent
                visible: LockService.authenticating
                indicatorSize: Math.round(18 * root.uiScale)
                indicatorInset: 0
                trackThickness: Math.max(2, Math.round(2.4 * root.uiScale))
                indeterminate: true
                color: Theme.scheme.primary
                trackColor: Theme.stateLayer(Theme.scheme.primary, 0.18)
            }

            TapHandler {
                enabled: root.buffer.length > 0 && !LockService.authenticating

                onTapped: LockService.revealPassword = !LockService.revealPassword
            }

            HoverHandler {
                enabled: root.buffer.length > 0 && !LockService.authenticating
                cursorShape: Qt.PointingHandCursor
            }
        }

        Item {
            id: inputArea

            width: parent.width - iconWrapper.width - enterButton.width - parent.spacing * 2
            height: parent.height

            M3Text {
                anchors {
                    left: parent.left
                    leftMargin: Math.round(2 * root.uiScale)
                    verticalCenter: parent.verticalCenter
                }
                width: Math.max(0, parent.width - Math.round(2 * root.uiScale))
                text: root.statusText
                color: root.success
                    ? Theme.scheme.primary
                    : root.hasError ? Theme.scheme.error : Theme.scheme.onSurfaceVariant
                elide: Text.ElideRight
                font.pixelSize: Math.round(15 * root.uiScale)
                font.weight: root.success ? Font.DemiBold : Font.Normal
                opacity: root.buffer.length === 0 ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Motion.durationExpressiveDefaultEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.expressiveDefaultEffectsCurve
                    }
                }
            }

            ListView {
                id: charList

                anchors {
                    left: parent.left
                    leftMargin: Math.round(2 * root.uiScale)
                    verticalCenter: parent.verticalCenter
                }
                width: parent.width
                height: root.dotSize
                orientation: Qt.Horizontal
                spacing: root.dotSpacing
                interactive: false
                clip: true
                visible: count > 0
                // Keep the newest character visible by sliding the masked text
                // left once it outgrows the fixed-width pill.
                contentX: Math.max(0, contentWidth - width)

                Behavior on contentX {
                    enabled: !Motion.reducedMotion

                    NumberAnimation {
                        duration: Motion.scaledDuration(160)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.standardDecelerateCurve
                    }
                }

                model: ScriptModel {
                    values: root.buffer.split("")
                }

                delegate: Item {
                    id: char

                    required property int index

                    implicitHeight: root.dotSize
                    implicitWidth: Math.round(root.dotSize * 1.55)
                    opacity: 0

                    ListView.onRemove: {
                        initAnim.stop();
                        removeAnim.start();
                    }

                    ParallelAnimation {
                        id: initAnim

                        running: true

                        NumberAnimation {
                            target: char
                            property: "implicitWidth"
                            from: Math.round(root.dotSize * 0.45)
                            to: Math.round(root.dotSize * 1.55)
                            duration: Motion.scaledDuration(300)
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Motion.expressiveGentleSpatialCurve
                        }

                        NumberAnimation {
                            target: char
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: Motion.scaledDuration(160)
                        }

                        NumberAnimation {
                            target: charShape
                            property: "scale"
                            from: 0
                            to: 1
                            duration: Motion.scaledDuration(320)
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Motion.expressiveFastSpatialCurve
                        }
                    }

                    SequentialAnimation {
                        id: removeAnim

                        PropertyAction {
                            target: char
                            property: "ListView.delayRemove"
                            value: true
                        }

                        ParallelAnimation {
                            NumberAnimation {
                                target: char
                                property: "opacity"
                                to: 0
                                duration: Motion.scaledDuration(130)
                            }

                            NumberAnimation {
                                target: charShape
                                property: "scale"
                                to: 0.25
                                duration: Motion.scaledDuration(160)
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Motion.standardAccelerateCurve
                            }
                        }

                        PropertyAction {
                            target: char
                            property: "ListView.delayRemove"
                            value: false
                        }
                    }

                    Rectangle {
                        id: charShape

                        anchors.centerIn: parent
                        width: root.dotSize
                        height: root.dotSize
                        radius: {
                            switch (char.index % 4) {
                            case 1:
                                return width * 0.34;
                            case 2:
                                return width * 0.2;
                            case 3:
                                return width * 0.44;
                            default:
                                return width / 2;
                            }
                        }
                        color: Theme.scheme.onSurface
                        opacity: root.revealPassword ? 0 : 1

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Motion.durationShort
                            }
                        }
                    }

                    M3Text {
                        anchors.centerIn: parent
                        text: root.buffer[char.index] ?? ""
                        color: Theme.scheme.onSurface
                        font.pixelSize: Math.round(root.dotSize * 1.7)
                        opacity: root.revealPassword ? 1 : 0
                        visible: opacity > 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Motion.durationShort
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: enterButton

            width: parent.height
            height: parent.height
            opacity: LockService.authenticating ? 0 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.durationShort
                }
            }

            Rectangle {
                id: enterShape

                anchors.centerIn: parent
                width: parent.width
                height: parent.height
                radius: width / 2
                color: root.success || root.buffer.length > 0 ? Theme.scheme.primary : Theme.scheme.surfaceContainerHigh
                scale: {
                    if (root.success)
                        return 1;
                    if (root.buffer.length === 0)
                        return 0.86;
                    if (enterMouse.pressed)
                        return 0.9;
                    if (enterMouse.containsMouse)
                        return 1.04;
                    return 1;
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Motion.durationMedium
                    }
                }

                Behavior on scale {
                    enabled: !Motion.reducedMotion

                    SpringAnimation {
                        spring: Motion.fastSpatialSpring
                        damping: Motion.fastSpatialDamping
                        mass: Motion.fastSpatialMass
                        epsilon: Motion.fastSpatialEpsilon
                    }
                }
            }

            M3Icon {
                anchors.centerIn: parent
                name: root.success ? "check" : "arrow_forward"
                size: Math.round(18 * root.uiScale)
                color: root.success || root.buffer.length > 0 ? Theme.scheme.onPrimary : Theme.scheme.onSurfaceVariant
                opacity: root.success || root.buffer.length > 0 ? 1 : 0.55

                Behavior on color {
                    ColorAnimation {
                        duration: Motion.durationMedium
                    }
                }
            }

            MouseArea {
                id: enterMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: root.buffer.length > 0 && !root.success ? Qt.PointingHandCursor : Qt.ArrowCursor
                enabled: LockService.promptEnabled

                onClicked: {
                    if (root.buffer.length > 0)
                        root.submit();
                    else
                        root.forceActiveFocus();
                }
            }
        }
    }

    SequentialAnimation {
        id: successPop

        NumberAnimation {
            target: root
            property: "scale"
            from: 1
            to: 1.018
            duration: Motion.scaledDuration(150)
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: root
            property: "scale"
            from: 1.018
            to: 1
            duration: Motion.scaledDuration(240)
            easing.type: Easing.OutBack
        }
    }

    onSuccessChanged: {
        if (root.success && !Motion.reducedMotion)
            successPop.restart();
    }

    SequentialAnimation {
        id: shakeAnim

        NumberAnimation {
            target: shakeTranslate
            property: "x"
            from: 0
            to: -7
            duration: Motion.scaledDuration(45)
        }

        NumberAnimation {
            target: shakeTranslate
            property: "x"
            from: -7
            to: 7
            duration: Motion.scaledDuration(55)
        }

        NumberAnimation {
            target: shakeTranslate
            property: "x"
            from: 7
            to: -5
            duration: Motion.scaledDuration(55)
        }

        NumberAnimation {
            target: shakeTranslate
            property: "x"
            from: -5
            to: 5
            duration: Motion.scaledDuration(55)
        }

        NumberAnimation {
            target: shakeTranslate
            property: "x"
            from: 5
            to: 0
            duration: Motion.scaledDuration(70)
            easing.type: Easing.OutCubic
        }
    }

    Connections {
        target: LockService

        function onResultRevisionChanged(): void {
            if (LockService.errorMessage.length > 0 && !Motion.reducedMotion)
                shakeAnim.restart();
        }
    }
}
