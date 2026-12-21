pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components
import qs.src.features.home
import qs.src.services.home

// Configure sheet for one placed widget. The rows come from the widget
// definition's settings metadata, so every ported widget gets its options
// here without extra UI code.
Item {
    id: root

    property bool opened: false
    property string widgetId: ""

    signal closed()

    readonly property var widget: HomeService.widgetById(root.widgetId)
    readonly property var definition: root.widget ? WidgetRegistry.find(root.widget.type) : null

    visible: opacity > 0.01
    opacity: root.opened ? 1 : 0

    Behavior on opacity {
        NumberAnimation { duration: Motion.durationShort; easing.type: Easing.OutCubic }
    }

    function open(id): void {
        root.widgetId = String(id ?? "");
        root.opened = true;
        Qt.callLater(() => sheetScope.forceActiveFocus());
    }

    function close(): void {
        if (!root.opened)
            return;
        root.opened = false;
        root.closed();
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.colors.scrim
        opacity: 0.32

        TapHandler {
            onTapped: root.close()
        }
    }

    FocusScope {
        id: sheetScope

        anchors.fill: parent
        focus: root.opened

        Keys.onEscapePressed: root.close()

        M3Surface {
            id: sheet

            anchors.centerIn: parent
            width: Math.min(540, Math.max(280, root.width - Metrics.xl * 2))
            height: Math.min(root.height - Metrics.xl * 2,
                column.implicitHeight + Metrics.xl * 2)
            radius: Metrics.radiusXl
            surfaceColor: Theme.colors.surfaceContainer

            ColumnLayout {
                id: column

                anchors.fill: parent
                anchors.margins: Metrics.xl
                spacing: Metrics.md

                Item {
                    Layout.fillWidth: true
                    implicitHeight: Math.max(headerText.implicitHeight, closeButton.height)

                    M3Text {
                        id: headerText

                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: (root.definition ? root.definition.name : qsTr("Widget"))
                            + " " + qsTr("settings")
                        role: Typography.HeadlineSmall
                    }

                    M3IconButton {
                        id: closeButton

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        iconName: "close"
                        accessibleLabel: qsTr("Close")
                        onClicked: root.close()
                    }
                }

                Flickable {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(settingsColumn.implicitHeight,
                        Math.max(0, root.height - 220))
                    contentWidth: width
                    contentHeight: settingsColumn.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: settingsColumn

                        width: parent.width
                        spacing: Metrics.sm

                        Repeater {
                            model: root.definition ? root.definition.settings : []

                            delegate: WidgetSettingRow {
                                required property var modelData

                                width: settingsColumn.width
                                entry: modelData
                                currentValue: {
                                    const stored = root.widget?.config?.[modelData.key];
                                    return stored === undefined ? modelData.defaultValue : stored;
                                }
                                onValueEdited: (key, value) => {
                                    const text = String(value ?? "");
                                    if (text === String(modelData.defaultValue ?? ""))
                                        HomeService.clearWidgetConfig(root.widgetId, key);
                                    else
                                        HomeService.setWidgetConfig(root.widgetId, key, text);
                                }
                            }
                        }
                    }
                }

                M3Text {
                    Layout.fillWidth: true
                    visible: root.definition && root.definition.settings.length === 0
                    text: qsTr("This widget has no options yet.")
                    role: Typography.BodyMedium
                    muted: true
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }
}
