pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import Ateria.Clipboard
import qs.src.design.components
import qs.src.design

T.AbstractButton {
    id: root

    required property var entry
    property bool selected: false

    readonly property bool isImage: root.entry !== null && root.entry !== undefined && root.entry.kind === "image"
    readonly property string thumbnailSource: root.isImage
        ? ClipboardThumbnails.imageSource(root.entry.id) : ""
    readonly property string mediaLabel: {
        const format = String(root.entry && root.entry.mediaFormat || "").toUpperCase();
        return format.length > 0 ? qsTr("%1 image").arg(format) : qsTr("Image");
    }
    readonly property string mediaDetails: {
        if (!root.isImage)
            return "";

        const parts = [];
        if (root.entry.mediaWidth > 0 && root.entry.mediaHeight > 0)
            parts.push(root.entry.mediaWidth + " × " + root.entry.mediaHeight);
        if (root.entry.mediaSize)
            parts.push(root.entry.mediaSize);
        return parts.join(" · ");
    }

    implicitHeight: 72
    leftPadding: Metrics.spacingMd
    rightPadding: Metrics.spacingMd
    focusPolicy: Qt.NoFocus
    hoverEnabled: true
    Accessible.name: root.isImage
        ? root.mediaLabel + (root.mediaDetails.length > 0 ? ", " + root.mediaDetails : "")
        : (root.entry ? root.entry.preview : qsTr("Clipboard entry"))

    background: Rectangle {
        radius: Metrics.radiusMd
        color: root.selected ? Theme.scheme.secondaryContainer : "transparent"

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.selected ? Theme.scheme.onSecondaryContainer : Theme.scheme.onSurface
            opacity: root.down ? Theme.statePressedOpacity : root.hovered ? Theme.stateHoverOpacity : 0
        }
    }

    contentItem: RowLayout {
        spacing: Metrics.spacingMd

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 88
            Layout.preferredHeight: 56
            visible: root.isImage
            radius: Metrics.radiusSm
            color: Theme.scheme.surfaceContainerHighest
            clip: true

            Image {
                id: preview

                anchors.fill: parent
                source: root.thumbnailSource
                sourceSize: Qt.size(176, 112)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
                smooth: true
                visible: status === Image.Ready
            }

            M3Icon {
                anchors.centerIn: parent
                visible: preview.status !== Image.Ready
                name: preview.status === Image.Error ? "broken_image" : "image"
                size: 24
                color: Theme.scheme.onSurfaceVariant
            }
        }

        M3Icon {
            Layout.alignment: Qt.AlignVCenter
            visible: !root.isImage
            name: "content_paste"
            size: 22
            color: root.selected ? Theme.scheme.onSecondaryContainer : Theme.scheme.onSurfaceVariant
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            M3Text {
                Layout.fillWidth: true
                text: root.isImage ? root.mediaLabel : (root.entry ? root.entry.preview : "")
                color: root.selected ? Theme.scheme.onSecondaryContainer : Theme.scheme.onSurface
                elide: Text.ElideRight
                maximumLineCount: root.isImage ? 1 : 2
                wrapMode: root.isImage ? Text.NoWrap : Text.Wrap
                font.pixelSize: 15
            }

            M3Text {
                Layout.fillWidth: true
                visible: root.isImage && root.mediaDetails.length > 0
                text: root.mediaDetails
                color: root.selected ? Theme.scheme.onSecondaryContainer : Theme.scheme.onSurfaceVariant
                elide: Text.ElideRight
                font.pixelSize: 12
            }
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }
}
