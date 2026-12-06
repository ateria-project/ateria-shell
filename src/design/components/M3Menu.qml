import QtQuick
import Quickshell
import qs.src.design

// Generic popup menu. The model is any list of M3MenuItem-compatible objects
// (QsMenuEntry works directly).
PopupWindow {
    id: root

    property Item anchorItem: null
    property var model: null
    property bool canGoBack: false

    signal entryActivated(var entry)
    signal submenuRequested(var entry)
    signal backRequested()

    visible: false
    color: "transparent"
    implicitWidth: 240
    implicitHeight: Math.min(480, column.implicitHeight + 8)
    grabFocus: true

    anchor {
        item: root.anchorItem
        edges: Edges.Bottom | Edges.Right
        gravity: Edges.Bottom | Edges.Left
        adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide
        margins.bottom: Metrics.xs
    }

    onClosed: root.visible = false

    M3Surface {
        anchors.fill: parent
        radius: Metrics.radiusSm
        surfaceColor: Theme.colors.surfaceContainerHigh

        Flickable {
            anchors.fill: parent
            contentWidth: width
            contentHeight: column.implicitHeight + 8
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

            Column {
                id: column
                width: parent.width
                y: 4
                spacing: 0

                M3Button {
                    visible: root.canGoBack
                    width: parent.width
                    style: M3Button.Text
                    text: "Back"
                    iconName: "arrow_back"
                    onClicked: root.backRequested()
                }

                Repeater {
                    model: root.model

                    delegate: M3MenuItem {
                        required property var modelData

                        width: column.width
                        entry: modelData
                        onActivated: entry => {
                            root.entryActivated(entry);
                            root.visible = false;
                        }
                        onSubmenuRequested: entry => root.submenuRequested(entry)
                    }
                }
            }
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.visible
        onActivated: root.visible = false
    }
}
