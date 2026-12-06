import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.src.design

// Modal confirmation dialog.
Popup {
    id: root

    property string title: ""
    property string message: ""
    property string confirmText: "OK"
    property string cancelText: "Cancel"
    property bool destructive: false

    signal confirmed()
    signal cancelled()

    property bool confirmedAction: false

    parent: Overlay.overlay ?? root.parent
    anchors.centerIn: parent
    modal: true
    dim: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: Metrics.lg
    implicitWidth: 360

    onClosed: {
        if (!root.confirmedAction)
            root.cancelled();
        root.confirmedAction = false;
    }

    background: M3Surface {
        radius: Metrics.radiusLg
        surfaceColor: Theme.colors.surfaceContainerHigh
    }

    contentItem: ColumnLayout {
        spacing: Metrics.md

        M3Text {
            Layout.fillWidth: true
            text: root.title
            role: Typography.TitleMedium
            wrapMode: Text.Wrap
            elide: Text.ElideNone
        }

        M3Text {
            Layout.fillWidth: true
            text: root.message
            role: Typography.BodyMedium
            muted: true
            wrapMode: Text.Wrap
            elide: Text.ElideNone
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignRight
            spacing: Metrics.sm

            M3Button {
                style: M3Button.Text
                text: root.cancelText
                onClicked: root.close()
            }

            M3Button {
                style: root.destructive ? M3Button.Filled : M3Button.Tonal
                text: root.confirmText
                onClicked: {
                    root.confirmedAction = true;
                    root.confirmed();
                    root.close();
                }
            }
        }
    }
}
