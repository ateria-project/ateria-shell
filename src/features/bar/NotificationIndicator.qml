import QtQuick
import QtQuick.Templates as T
import qs.src.app
import qs.src.design
import qs.src.design.components
import qs.src.services.notifications

T.AbstractButton {
    id: root

    property var screen: null
    readonly property int notificationCount: NotificationService.nonTransientCount
    readonly property string displayedCount: root.notificationCount > 99 ? "99+" : String(root.notificationCount)
    readonly property bool doNotDisturb: NotificationService.doNotDisturb
    readonly property bool active: SurfaceController.notificationsOpen
        && SurfaceController.notificationsScreen === root.screen
    readonly property color contentColor: root.active
        ? Theme.accentContent("notifications") : Theme.colors.onSurface

    implicitWidth: 44
    implicitHeight: 28
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    horizontalPadding: 10
    scale: root.down ? 0.96 : 1
    Accessible.role: Accessible.Button
    Accessible.name: root.doNotDisturb
        ? "Do Not Disturb enabled"
        : (root.notificationCount > 0 ? root.notificationCount + " notifications" : "No notifications")
    onClicked: SurfaceController.toggle("notifications", root.screen, true)

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    background: Rectangle {
        radius: Metrics.radiusFull
        color: root.active ? Theme.accentFill("notifications") : Theme.pillRest

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.contentColor
            opacity: root.down ? 0.12 : root.hovered ? 0.08 : root.visualFocus ? 0.12 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.durationShort
                    easing.type: Motion.easingStandard
                    easing.bezierCurve: Motion.standardCurve
                }
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: Motion.durationMedium
                easing.type: Motion.easingStandard
                easing.bezierCurve: Motion.standardCurve
            }
        }
    }

    contentItem: Item {
        M3Icon {
            anchors.centerIn: parent
            visible: root.doNotDisturb || root.notificationCount === 0
            name: root.doNotDisturb ? "notifications_paused" : "notifications_none"
            size: 20
            filled: false
            color: root.contentColor
        }

        M3Text {
            anchors.centerIn: parent
            visible: !root.doNotDisturb && root.notificationCount > 0
            text: root.displayedCount
            color: root.contentColor
            font.pixelSize: 14
            font.weight: Font.DemiBold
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
