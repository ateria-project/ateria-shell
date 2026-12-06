import QtQuick
import QtQuick.Templates as T
import qs.src.design

// One menu row. Separators and submenus are explicit.
T.AbstractButton {
    id: root

    property var entry: null
    property bool separator: entry ? Boolean(entry.isSeparator) : false
    property string iconSource: entry ? String(entry.icon ?? "") : ""
    property bool hasChildren: entry ? Boolean(entry.hasChildren) : false
    property int checkState: entry ? Number(entry.checkState ?? Qt.Unchecked) : Qt.Unchecked

    signal activated(var entry)
    signal submenuRequested(var entry)

    implicitHeight: root.separator ? 9 : 36
    enabled: !root.separator && (root.entry ? Boolean(root.entry.enabled) : true)
    hoverEnabled: !root.separator
    focusPolicy: root.separator ? Qt.NoFocus : Qt.StrongFocus
    Accessible.role: Accessible.MenuItem
    Accessible.name: root.entry ? String(root.entry.text ?? "") : ""

    background: Rectangle {
        radius: Metrics.radiusSm
        color: root.separator ? "transparent"
            : (root.hovered || root.visualFocus ? Theme.pillRest : "transparent")
    }

    contentItem: Item {
        anchors.fill: parent

        Rectangle {
            visible: root.separator
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 1
            color: Theme.colors.outlineVariant
        }

        Row {
            visible: !root.separator
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                leftMargin: Metrics.md
                rightMargin: Metrics.md
            }
            spacing: Metrics.sm

            M3Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.checkState === Qt.Checked
                name: "check"
                size: Metrics.iconSm
            }

            M3Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - (root.hasChildren ? 24 : 0) - (root.checkState === Qt.Checked ? 24 : 0)
                text: root.entry ? String(root.entry.text ?? "") : ""
                role: Typography.BodyMedium
                elide: Text.ElideRight
            }

            M3Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.hasChildren
                name: "chevron_right"
                size: Metrics.iconSm
            }
        }
    }

    onClicked: {
        if (root.separator || !root.entry)
            return;
        if (root.hasChildren) {
            root.submenuRequested(root.entry);
            return;
        }
        root.entry.triggered();
        root.activated(root.entry);
    }

    HoverHandler { cursorShape: root.separator ? Qt.ArrowCursor : Qt.PointingHandCursor }
}
