pragma ComponentBehavior: Bound

import QtQuick
import Qt5Compat.GraphicalEffects
import qs.src.design
import qs.src.design.components
import qs.src.services.home
import "../components"

// Port of end4's StickerWidget: a freely rotated image with a colored outline
// that accepts image drops. Rotation and outline are widget settings; the
// cell owns the footprint.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null
    property bool dropHover: false

    readonly property string imagePath: String(root.widgetConfig.path ?? "")
    readonly property real imageRotation: Number(root.widgetConfig.rotation ?? 0)
    readonly property color outlineColor: String(root.widgetConfig.outlineColor ?? "#ffffff")
    readonly property real outlineWidth: Number(root.widgetConfig.outlineWidth ?? 8)
    readonly property real stickerSize: Math.max(24,
        Math.min(root.width, root.height) - Metrics.sm * 2)
    readonly property var acceptedExtensions: ["png", "svg", "webp", "gif",
        "jpg", "jpeg", "avif", "bmp", "tiff", "tif"]

    function acceptDrop(drop): void {
        if (!drop.hasUrls || drop.urls.length === 0)
            return;
        const cleanPath = drop.urls[0].toString().replace(/^file:\/\//, "");
        const extension = cleanPath.split(".").pop().toLowerCase();
        if (root.acceptedExtensions.indexOf(extension) === -1)
            return;
        HomeService.setWidgetConfig(root.widgetId, "path", cleanPath);
    }

    Item {
        id: contentItem

        anchors.centerIn: parent
        width: root.stickerSize
        height: root.stickerSize
        rotation: root.imageRotation

        Image {
            id: stickerImage

            anchors.fill: parent
            source: root.imagePath
            fillMode: Image.PreserveAspectFit
            cache: false
            antialiasing: true
            asynchronous: true
            sourceSize.width: parent.width * 2
            sourceSize.height: parent.height * 2
            visible: root.imagePath !== "" && status === Image.Ready

            layer.enabled: true
            layer.effect: DropShadow {
                horizontalOffset: 0
                verticalOffset: 0
                radius: 4
                spread: root.outlineWidth / 24
                samples: 24
                color: root.outlineColor
                transparentBorder: true
            }
        }

        M3Icon {
            anchors.centerIn: parent
            name: root.dropHover ? "download" : "sticker"
            filled: root.dropHover
            size: contentItem.width / 3
            color: root.dropHover
                ? Theme.colors.primary
                : Theme.colors.onPrimaryContainer
            visible: root.imagePath === "" || stickerImage.status !== Image.Ready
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

    TapHandler {
        acceptedButtons: Qt.LeftButton
        onDoubleTapped: HomeService.setWidgetConfig(root.widgetId, "rotation", "0")
    }
}
