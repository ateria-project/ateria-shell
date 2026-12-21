pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.src.design
import qs.src.design.components
import qs.src.services.home
import "../components"

// Port of end4's ImageCardWidget: a rounded image card that accepts image
// drops. Size modes are expressed through the grid cell instead of an
// internal resize handle.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null
    property bool dropHover: false

    readonly property string imagePath: String(root.widgetConfig.path ?? "")
    readonly property var acceptedExtensions: ["png", "jpg", "jpeg", "webp",
        "avif", "bmp", "gif", "tiff", "tif"]

    function acceptDrop(drop): void {
        if (!drop.hasUrls || drop.urls.length === 0)
            return;
        const cleanPath = drop.urls[0].toString().replace(/^file:\/\//, "");
        const extension = cleanPath.split(".").pop().toLowerCase();
        if (root.acceptedExtensions.indexOf(extension) === -1)
            return;
        HomeService.setWidgetConfig(root.widgetId, "path", cleanPath);
    }

    WidgetCard {
        id: card

        anchors.fill: parent
        backgroundMode: "transparent"

        ClippingRectangle {
            anchors.fill: parent
            radius: card.cardRadius
            color: "transparent"

            Image {
                anchors.fill: parent
                source: root.imagePath
                sourceSize: Qt.size(Math.max(1, Math.ceil(width)), Math.max(1, Math.ceil(height)))
                visible: root.imagePath !== "" && status === Image.Ready
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                smooth: true
            }

            M3Icon {
                anchors.centerIn: parent
                name: root.dropHover ? "download" : "image"
                filled: root.dropHover
                size: Math.min(card.width, card.height) / 3
                color: root.dropHover
                    ? Theme.colors.primary
                    : Theme.colors.onPrimaryContainer
                visible: root.imagePath === ""
            }

            DropArea {
                anchors.fill: parent
                keys: ["text/uri-list"]
                onEntered: drag => {
                    drag.accept(Qt.CopyAction);
                    root.dropHover = true;
                }
                onExited: root.dropHover = false
                onDropped: drop => {
                    root.acceptDrop(drop);
                    root.dropHover = false;
                }
            }
        }
    }
}
