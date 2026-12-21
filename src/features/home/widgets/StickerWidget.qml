pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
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
            // Decode at the size it is shown at. The previous 2x texture had
            // four times the pixels for no visible gain on 1x outputs.
            sourceSize.width: Math.max(1, Math.ceil(parent.width))
            sourceSize.height: Math.max(1, Math.ceil(parent.height))
            visible: root.imagePath !== "" && status === Image.Ready

            layer.enabled: root.imagePath !== "" && status === Image.Ready
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: root.outlineColor
                shadowBlur: 0.1
                // The outline width maps to how far the silhouette grows.
                shadowScale: 1 + root.outlineWidth / 320
                shadowOpacity: 1.0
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
