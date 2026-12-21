pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components
import qs.src.services.notes
import "../components"

// Port of end4's NotesWidget: a flippable card with a note list and an editor.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null

    property string mode: "list"
    property string draftText: ""
    property string editingNoteId: ""

    function openNewNote(): void {
        root.editingNoteId = "";
        root.draftText = "";
        flipCard.flip();
    }

    function openNote(note): void {
        root.editingNoteId = String(note.id ?? "");
        root.draftText = String(note.content ?? "");
        flipCard.flip();
    }

    function saveAndBack(): void {
        if (root.draftText.trim().length > 0) {
            if (root.editingNoteId.length > 0)
                NotesService.updateNote(root.editingNoteId, root.draftText);
            else
                NotesService.addNote(root.draftText);
        }
        flipCard.flip();
    }

    function cardColor(index): color {
        const position = index % 3;
        if (position === 0)
            return Theme.colors.primary;
        if (position === 1)
            return Theme.colors.secondary;
        return Theme.colors.tertiary;
    }

    function cardTextColor(index): color {
        const position = index % 3;
        if (position === 0)
            return Theme.colors.onPrimary;
        if (position === 1)
            return Theme.colors.onSecondary;
        return Theme.colors.onTertiary;
    }

    onModeChanged: {
        if (root.home)
            root.home.requestKeyboard(root.mode === "edit");
        if (root.mode === "edit")
            Qt.callLater(() => noteEditor.forceActiveFocus());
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
                        text: qsTr("Notes")
                        font.pixelSize: 20
                        font.weight: Font.Medium
                        color: Theme.colors.onPrimaryContainer
                    }

                    Item { Layout.fillWidth: true }

                    M3IconButton {
                        buttonSize: 38
                        iconName: "add"
                        style: M3Button.Filled
                        accessibleLabel: qsTr("New note")
                        onClicked: root.openNewNote()
                    }
                }

                ListView {
                    id: notesList

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: NotesService.list

                    delegate: Rectangle {
                        id: noteCard

                        required property var modelData
                        required property int index

                        width: notesList.width
                        height: 55
                        radius: 17
                        color: root.cardColor(noteCard.index)

                        M3Text {
                            anchors.left: parent.left
                            anchors.right: deleteButton.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            text: String(noteCard.modelData.content ?? "")
                            color: root.cardTextColor(noteCard.index)
                            elide: Text.ElideRight
                        }

                        M3IconButton {
                            id: deleteButton

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            buttonSize: 32
                            iconSize: 18
                            iconName: "delete"
                            containerColor: "transparent"
                            contentColor: root.cardTextColor(noteCard.index)
                            accessibleLabel: qsTr("Delete note")
                            onClicked: NotesService.deleteNote(noteCard.modelData.id)
                        }

                        TapHandler {
                            onTapped: root.openNote(noteCard.modelData)
                        }
                    }
                }

                M3Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: NotesService.list.length === 0
                    text: qsTr("No notes yet")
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
                        accessibleLabel: qsTr("Save note")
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
                        contentHeight: noteEditor.height
                        boundsBehavior: Flickable.StopAtBounds
                        clip: true

                        TextEdit {
                            id: noteEditor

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
                        visible: noteEditor.text.length === 0
                        text: qsTr("Type your note…")
                        muted: true
                    }
                }
            }
        }
    }
}
