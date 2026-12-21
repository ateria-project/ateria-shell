pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.src.design
import qs.src.design.components
import qs.src.services.home
import "../components"

// Port of end4's CustomImage: an image masked into a Material shape. Drop an
// image to set it; the shape is a widget setting.
//
// Both effects are MultiEffect now: the shadow is one blurred silhouette pass,
// and the shape mask reuses MultiEffect's mask stage instead of Qt5Compat's
// OpacityMask, which kept a whole extra effects module (and its shaders) in
// memory for every widget process. They run as layer effects so the contents
// stay in the normal render path and update when the shape or image changes.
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

        // Draw the shape once into maskShape and reuse maskTexture for both
        // the shadow and the masked content instead of 3 separate Canvases.
        MaterialShape {
            id: maskShape

            anchors.fill: parent
            color: Theme.colors.primaryContainer
            shapeName: root.shapeName
            visible: false
        }

        ShaderEffectSource {
            id: maskTexture

            anchors.fill: maskShape
            sourceItem: maskShape
            hideSource: true
        }

        MultiEffect {
            anchors.fill: parent
            source: maskTexture
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.35)
            shadowBlur: 0.7
            shadowOpacity: 1.0
            autoPaddingEnabled: false
        }

        Item {
            id: imageShape

            anchors.fill: parent

            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: maskTexture
                // Soften the threshold so the shape edge does not alias.
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.colors.primaryContainer
            }

            Image {
                anchors.fill: parent
                source: root.imagePath
                fillMode: Image.PreserveAspectCrop
                cache: false
                asynchronous: true
                antialiasing: true
                sourceSize.width: Math.max(1, Math.ceil(parent.width))
                sourceSize.height: Math.max(1, Math.ceil(parent.height))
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
