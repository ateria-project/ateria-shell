pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import qs.src.design.components
import qs.src.features.notifications
import qs.src.design

T.Control {
    id: root

    required property var group
    property bool expanded: false
    property bool showSeparator: true
    property bool drawSeparator: true
    property int previewLimit: 4
    property real maximumExpandedHeight: 0
    property var isMemberExpanded: notification => NotificationController.isExpanded(notification)
    property var toggleMemberExpanded: notification => NotificationController.toggleExpanded(notification)
    property bool memberSwipeEnabled: false
    property var dismissMember: notification => {}
    property color toggleContainerColor: Theme.scheme.surfaceContainerHighest

    readonly property var notifications: root.group && root.group.notifications ? root.group.notifications : []
    readonly property var latestNotification: root.group ? root.group.latestNotification : null
    readonly property int notificationCount: root.notifications.length
    readonly property string appIconSource: root.group ? String(root.group.appIconSource || "") : ""
    readonly property real memberContentHeight: memberColumn.implicitHeight
    readonly property real expandedContentHeight: root.maximumExpandedHeight > 0 ? Math.min(root.memberContentHeight, root.maximumExpandedHeight) : root.memberContentHeight

    // QtQuick.Templates.Control does not derive its implicit size from the
    // content item. Without this, every notification card collapses to zero
    // height inside both the panel and the popup overlay.
    implicitWidth: root.contentItem
        ? root.contentItem.implicitWidth + root.leftPadding + root.rightPadding
        : 0
    implicitHeight: root.contentItem
        ? root.contentItem.implicitHeight + root.topPadding + root.bottomPadding
        : 0

    signal expansionRequested

    leftPadding: Metrics.spacingLg
    rightPadding: Metrics.spacingLg
    topPadding: Metrics.spacingLg
    bottomPadding: root.expanded ? Metrics.spacingSm : Metrics.spacingLg

    contentItem: ColumnLayout {
        id: groupContent

        spacing: Metrics.spacingMd

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: Metrics.spacingLg
            rowSpacing: Metrics.spacingSm

            Item {
                Layout.row: 0
                Layout.column: 0
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                Layout.alignment: Qt.AlignVCenter

                Rectangle {
                    anchors.fill: parent
                    radius: Metrics.radiusFull
                    color: Theme.scheme.primaryContainer
                    visible: !groupIcon.visible

                    M3Icon {
                        anchors.centerIn: parent
                        name: "notifications"
                        size: 19
                        color: Theme.scheme.onPrimaryContainer
                    }
                }

                Image {
                    id: groupIcon

                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    source: root.appIconSource
                    sourceSize.width: width
                    sourceSize.height: height
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    visible: root.appIconSource.length > 0 && status !== Image.Error
                }
            }

            M3Text {
                Layout.row: 0
                Layout.column: 1
                Layout.fillWidth: true
                text: qsTr("%1  •  %2").arg(root.group ? root.group.sourceName : qsTr("Notification")).arg(NotificationController.relativeTime(root.latestNotification))
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                color: Theme.scheme.onSurfaceVariant
                font.pixelSize: 14
            }

            T.AbstractButton {
                id: groupToggle

                Layout.row: 0
                Layout.column: 2
                Layout.alignment: Qt.AlignVCenter
                focusPolicy: Qt.StrongFocus
                hoverEnabled: true
                // The template button does not derive its implicit size from
                // the content item. Without this the chevron renders but has
                // a zero-sized hit area, so grouped cards cannot be expanded.
                implicitWidth: groupToggle.contentItem
                    ? groupToggle.contentItem.implicitWidth + groupToggle.leftPadding + groupToggle.rightPadding
                    : 0
                implicitHeight: groupToggle.contentItem
                    ? groupToggle.contentItem.implicitHeight + groupToggle.topPadding + groupToggle.bottomPadding
                    : 0
                leftPadding: Metrics.spacingSm
                rightPadding: Metrics.spacingSm
                topPadding: Metrics.spacingXs
                bottomPadding: Metrics.spacingXs
                spacing: Metrics.spacingXs
                scale: down ? 0.96 : 1
                Accessible.name: root.expanded ? qsTr("Collapse %1 notifications").arg(root.notificationCount) : qsTr("Expand %1 notifications").arg(root.notificationCount)
                onClicked: root.expansionRequested()

                contentItem: Item {
                    implicitWidth: toggleContent.implicitWidth
                    implicitHeight: toggleContent.implicitHeight

                    Row {
                        id: toggleContent

                        anchors.centerIn: parent
                        spacing: groupToggle.spacing

                        M3Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !root.expanded
                            text: String(root.notificationCount)
                            color: Theme.scheme.onSurfaceVariant
                            font.pixelSize: 14
                            font.weight: Font.Medium
                        }

                        M3Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "expand_more"
                            size: 18
                            color: Theme.scheme.onSurfaceVariant
                            rotation: root.expanded ? 180 : 0

                            Behavior on rotation {
                                NumberAnimation {
                                    duration: Motion.durationNotification
                                    easing.type: Motion.easingEmphasized
                                    easing.bezierCurve: Motion.emphasizedCurve
                                }
                            }
                        }
                    }
                }

                background: Rectangle {
                    radius: Metrics.radiusFull
                    color: root.toggleContainerColor

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Theme.scheme.onSurfaceVariant
                        opacity: groupToggle.down ? 0.12 : groupToggle.hovered ? 0.08 : groupToggle.visualFocus ? 0.12 : 0
                    }
                }

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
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

            ColumnLayout {
                visible: !root.expanded
                Layout.row: 1
                Layout.column: 1
                Layout.columnSpan: 2
                Layout.fillWidth: true
                spacing: Metrics.spacingSm

                Repeater {
                    model: !root.expanded ? Math.min(root.notificationCount, root.previewLimit) : 0

                    delegate: M3Text {
                        required property int index
                        readonly property var notificationItem: root.notifications[index]

                        Layout.fillWidth: true
                        text: NotificationController.previewText(notificationItem)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        color: Theme.scheme.onSurfaceVariant
                        font.pixelSize: 14
                    }
                }
            }
        }

        Item {
            id: expandedViewport

            visible: root.expanded
            clip: root.maximumExpandedHeight > 0 && root.memberContentHeight > root.maximumExpandedHeight
            Layout.fillWidth: true
            Layout.preferredHeight: root.expanded ? root.expandedContentHeight : 0

            Flickable {
                id: memberViewport

                anchors.fill: parent
                contentWidth: width
                contentHeight: root.memberContentHeight
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                interactive: root.maximumExpandedHeight > 0 && contentHeight > height

                Column {
                    id: memberColumn

                    width: parent.width
                    spacing: Metrics.spacingSm

                    Repeater {
                        model: root.expanded ? root.notifications : null

                        delegate: SwipeToDismiss {
                            id: memberDelegate

                            required property int index
                            required property var modelData

                            width: memberColumn.width
                            contentHeight: memberItem.implicitHeight
                            swipeEnabled: root.memberSwipeEnabled
                            collapseOnDismiss: false
                            // The parent card owns group geometry. Reporting a
                            // member's target height immediately prevents two
                            // sequential resize animations.
                            animateContentResize: false
                            showSeparator: memberDelegate.index < root.notificationCount - 1
                            onDismissed: {
                                if (modelData)
                                    root.dismissMember(modelData);
                            }

                            NotificationItem {
                                id: memberItem

                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    top: parent.top
                                }
                                notification: modelData
                                grouped: true
                                toggleContainerColor: root.toggleContainerColor
                                expanded: Boolean(notification && root.isMemberExpanded(notification))
                                relativeTime: NotificationController.relativeTime(notification)
                                showSeparator: index < root.notificationCount - 1
                                drawSeparator: false
                                onExpansionRequested: root.toggleMemberExpanded(notification)
                            }
                        }
                    }
                }
            }
        }
    }

    background: Item {
        Rectangle {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            height: 1
            color: Theme.scheme.outlineVariant
            opacity: 0.6
            visible: root.showSeparator && root.drawSeparator
        }
    }
}
