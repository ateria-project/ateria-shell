pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components
import qs.src.services.todo
import "../components"

// Port of end4's TodoWidget: a flippable card with tasks and a task editor.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null

    property string mode: "list"
    property string draftText: ""

    function openNewTask(): void {
        root.draftText = "";
        flipCard.flip();
    }

    function saveAndBack(): void {
        if (root.draftText.trim().length > 0)
            TodoService.addTask(root.draftText.trim());
        flipCard.flip();
    }

    function cardColor(index): color {
        const position = index % 3;
        if (position === 0)
            return Theme.colors.tertiary;
        if (position === 1)
            return Theme.colors.secondary;
        return Theme.colors.primary;
    }

    function cardTextColor(index): color {
        const position = index % 3;
        if (position === 0)
            return Theme.colors.onTertiary;
        if (position === 1)
            return Theme.colors.onSecondary;
        return Theme.colors.onPrimary;
    }

    onModeChanged: {
        if (root.home)
            root.home.requestKeyboard(root.mode === "edit");
        if (root.mode === "edit")
            Qt.callLater(() => taskEditor.forceActiveFocus());
    }

    WidgetPageFlip {
        id: flipCard

        anchors.fill: parent
        onFlipped: root.mode = root.mode === "list" ? "edit" : "list"

        WidgetCard {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10
                visible: root.mode === "list"

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    M3Text {
                        Layout.leftMargin: 8
                        text: qsTr("To-Do")
                        font.pixelSize: 20
                        font.weight: Font.Medium
                        color: Theme.colors.onPrimaryContainer
                    }

                    Item { Layout.fillWidth: true }

                    M3IconButton {
                        buttonSize: 38
                        iconName: "add"
                        style: M3Button.Filled
                        accessibleLabel: qsTr("New task")
                        onClicked: root.openNewTask()
                    }
                }

                ListView {
                    id: todoList

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: TodoService.list

                    delegate: Rectangle {
                        id: taskCard

                        required property var modelData
                        required property int index

                        width: todoList.width
                        height: 55
                        radius: 17
                        color: root.cardColor(taskCard.index)
                        opacity: taskCard.modelData.done ? 0.6 : 1

                        RowLayout {
                            anchors.left: parent.left
                            anchors.right: deleteButton.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 4

                            Rectangle {
                                Layout.preferredWidth: 26
                                Layout.preferredHeight: 26
                                radius: width / 2
                                color: taskCard.modelData.done
                                    ? Qt.rgba(root.cardTextColor(taskCard.index).r,
                                        root.cardTextColor(taskCard.index).g,
                                        root.cardTextColor(taskCard.index).b, 0.2)
                                    : "transparent"
                                border.width: 2
                                border.color: root.cardTextColor(taskCard.index)

                                M3Icon {
                                    anchors.centerIn: parent
                                    visible: taskCard.modelData.done
                                    name: "check"
                                    size: 16
                                    color: root.cardTextColor(taskCard.index)
                                }

                                TapHandler {
                                    onTapped: TodoService.toggleItem(taskCard.index)
                                }
                            }

                            M3Text {
                                Layout.fillWidth: true
                                text: String(taskCard.modelData.content ?? "")
                                color: root.cardTextColor(taskCard.index)
                                font.strikeout: taskCard.modelData.done
                                elide: Text.ElideRight
                            }
                        }

                        M3IconButton {
                            id: deleteButton

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            buttonSize: 32
                            iconSize: 18
                            iconName: "delete"
                            containerColor: "transparent"
                            contentColor: root.cardTextColor(taskCard.index)
                            accessibleLabel: qsTr("Delete task")
                            onClicked: TodoService.deleteItem(taskCard.index)
                        }
                    }
                }

                M3Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: TodoService.list.length === 0
                    text: qsTr("Nothing to do")
                    role: Typography.BodySmall
                    muted: true
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10
                visible: root.mode === "edit"

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    M3IconButton {
                        iconName: "arrow_back"
                        accessibleLabel: qsTr("Back")
                        onClicked: flipCard.flip()
                    }

                    Item { Layout.fillWidth: true }

                    M3IconButton {
                        iconName: "save"
                        style: M3Button.Filled
                        accessibleLabel: qsTr("Save task")
                        onClicked: root.saveAndBack()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 17
                    color: Theme.colors.surfaceContainerLow

                    Flickable {
                        anchors.fill: parent
                        anchors.margins: 8
                        contentWidth: width
                        contentHeight: taskEditor.height
                        boundsBehavior: Flickable.StopAtBounds
                        clip: true

                        TextEdit {
                            id: taskEditor

                            width: parent.width
                            text: root.draftText
                            wrapMode: TextEdit.Wrap
                            color: Theme.colors.onSurface
                            font.family: Typography.family
                            font.pixelSize: 16
                            selectByMouse: true
                            onTextChanged: root.draftText = text
                            Keys.onEscapePressed: flipCard.flip()
                        }
                    }

                    M3Text {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: 12
                        visible: taskEditor.text.length === 0
                        text: qsTr("Type your task…")
                        muted: true
                    }
                }
            }
        }
    }
}
