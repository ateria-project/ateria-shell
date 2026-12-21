pragma ComponentBehavior: Bound

import QtQuick
import Qt5Compat.GraphicalEffects
import qs.src.design
import qs.src.design.components
import qs.src.services.home
import "../components"

// Port of end4's CustomImage: an image masked into a Material shape. Drop an
// image to set it; the shape is a widget setting.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null
    property bool dropHover: false

    readonly property string imagePath: String(root.widgetConfig.path ?? "")
    readonly property string shapeName: String(root.widgetConfig.shape ?? "Cookie4Sided")
    readonly property real widgetSize: Math.max(40, Math.min(root.width, root.height))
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

    Item {
        anchors.centerIn: parent
        width: root.widgetSize
        height: root.widgetSize

        MaterialShape {
            id: shadowShape

            anchors.fill: parent
            color: Theme.colors.primaryContainer
            shapeName: root.shapeName
            visible: false
        }

        DropShadow {
            anchors.fill: shadowShape
            source: shadowShape
            radius: 8
            samples: radius * 2 + 1
            color: Qt.rgba(0, 0, 0, 0.35)
            transparentBorder: true
        }

        MaterialShape {
            id: imageShape

            anchors.fill: parent
            color: Theme.colors.primaryContainer
            shapeName: root.shapeName

            layer.enabled: true
            layer.effect: OpacityMask {
                maskSource: MaterialShape {
                    width: imageShape.width
                    height: imageShape.height
                    shapeName: root.shapeName
                }
            }

            Image {
                anchors.fill: parent
                source: root.imagePath
                fillMode: Image.PreserveAspectCrop
                cache: false
                asynchronous: true
                antialiasing: true
                sourceSize.width: parent.width
                sourceSize.height: parent.height
                visible: root.imagePath !== ""
            }

            M3Icon {
                anchors.centerIn: parent
                name: root.dropHover ? "download" : "image"
                filled: root.dropHover
                size: root.widgetSize / 3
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
