pragma ComponentBehavior: Bound

import QtQuick

// One passive background hit target for a full-window overlay. Place this
// before the excluded surface so interactive content remains above it.
MouseArea {
    id: root

    required property Item excludedItem
    property var additionalExcludedItems: []

    signal dismissed

    anchors.fill: parent
    acceptedButtons: Qt.LeftButton

    function containsPointer(item, mouse): bool {
        if (item === null || item === undefined)
            return false;

        const point = item.mapFromItem(root, mouse.x, mouse.y);
        return point.x >= 0 && point.y >= 0 && point.x < item.width && point.y < item.height;
    }

    onClicked: mouse => {
        if (root.containsPointer(root.excludedItem, mouse))
            return;

        for (const item of root.additionalExcludedItems) {
            if (root.containsPointer(item, mouse))
                return;
        }

        root.dismissed();
    }
}
