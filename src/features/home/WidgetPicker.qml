pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design
import qs.src.design.components
import qs.src.features.home

// Catalog sheet used in edit mode. Cards come straight from the registry, so
// a new widget appears here without touching this file.
Item {
    id: root

    property bool opened: false
    property int highlightedIndex: 0

    signal widgetChosen(string type)
    signal dismissed()

    function open(): void {
        root.highlightedIndex = 0;
        root.opened = true;
    }

    function close(): void {
        root.opened = false;
    }

    // Arrow keys walk the catalog, Enter picks. Returns true when consumed.
    function handleKey(event): bool {
        if (!root.opened)
            return false;
        const definitions = WidgetRegistry.all;
        const count = definitions.length;
        if (count === 0)
            return false;
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
            root.highlightedIndex = (root.highlightedIndex + count - 1) % count;
            return true;
        }
        if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
            root.highlightedIndex = (root.highlightedIndex + 1) % count;
            return true;
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.widgetChosen(definitions[root.highlightedIndex].type);
            return true;
        }
        return false;
    }

    visible: opacity > 0.01
    opacity: root.opened ? 1 : 0

    Behavior on opacity {
        NumberAnimation { duration: Motion.durationShort; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.colors.scrim
        opacity: 0.32

        TapHandler {
            onTapped: root.dismissed()
        }
    }

    M3Surface {
        id: sheet

        anchors.centerIn: parent
        width: Math.min(560, Math.max(280, root.width - Metrics.xl * 2))
        height: Math.min(root.height - Metrics.xl * 2, column.implicitHeight + Metrics.xl * 2)
        radius: Metrics.radiusXl
        surfaceColor: Theme.colors.surfaceContainer

        Column {
            id: column

            anchors.fill: parent
            anchors.margins: Metrics.xl
            spacing: Metrics.lg

            Item {
                width: parent.width
                height: Math.max(headerText.implicitHeight, closeButton.height)

                M3Text {
                    id: headerText

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Add widget")
                    role: Typography.HeadlineSmall
                }

                M3IconButton {
                    id: closeButton

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: "close"
                    accessibleLabel: qsTr("Close")
                    onClicked: root.dismissed()
                }
            }

            Flow {
                id: catalog

                width: parent.width
                spacing: Metrics.md

                Repeater {
                    model: WidgetRegistry.all

                    delegate: Rectangle {
                        required property var modelData
                        required property int index

                        width: (catalog.width - catalog.spacing) / 2
                        height: 108
                        radius: Metrics.radiusMd
                        color: cardHover.hovered || index === root.highlightedIndex
                            ? Theme.colors.surfaceContainerHigh
                            : Theme.colors.surfaceContainerLow
                        border.width: index === root.highlightedIndex ? 2 : 1
                        border.color: cardHover.hovered || index === root.highlightedIndex
                            ? Theme.colors.primary
                            : Theme.colors.outlineVariant

                        HoverHandler {
                            id: cardHover
                        }

                        TapHandler {
                            onTapped: root.widgetChosen(modelData.type)
                        }

                        Column {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: Metrics.md
                            spacing: Metrics.xs

                            M3Icon {
                                name: modelData.icon
                                size: Metrics.iconMd
                                color: Theme.colors.primary
                            }

                            M3Text {
                                width: parent.width
                                text: modelData.name
                                role: Typography.TitleSmall
                            }

                            M3Text {
                                width: parent.width
                                text: modelData.description
                                role: Typography.BodySmall
                                muted: true
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }
    }
}
