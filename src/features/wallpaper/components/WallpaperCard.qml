pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import Quickshell.Widgets
import qs.src.design
import qs.src.design.components
import qs.src.services.wallpaper
import "../WallpaperNaming.js" as Naming
import "../WallpaperSwitcher.js" as Switcher

// One card in the wallpaper hand: a Material 3 tonal surface with the
// wallpaper set into it like framed art, a rank and a caption. The surface
// follows the active light/dark scheme and lifts by tone instead of an outline.
Item {
    id: root

    required property url fileUrl
    required property int position
    required property string fileName

    property real focusStrength: 0
    property bool current: false
    property bool failed: false

    readonly property alias hovered: cardHover.hovered
    readonly property bool isVideo: WallpaperService.isVideoSource(root.fileUrl)
    readonly property var videoEntry: root.isVideo ? WallpaperService.entryFor(root.fileUrl) : null
    readonly property string cacheStatus: root.isVideo ? String(root.videoEntry?.status ?? "checking") : "ready"
    readonly property bool videoReady: root.cacheStatus === "ready" || root.cacheStatus === "original"
    readonly property bool selectable: !root.failed && (!root.isVideo || root.videoReady)
    readonly property bool preparing: root.isVideo && !root.failed
        && (root.cacheStatus === "checking" || root.cacheStatus === "queued"
            || root.cacheStatus === "converting")
    readonly property bool conversionFailed: root.isVideo && !root.failed
        && (root.cacheStatus === "invalid" || root.cacheStatus === "failed")
    readonly property real conversionProgress: Math.max(0,
        Math.min(1, Number(root.videoEntry?.progress ?? 0)))
    readonly property bool conversionDeterminate: root.cacheStatus === "converting"
        && root.conversionProgress > 0
    readonly property string preparationStatus: {
        switch (root.cacheStatus) {
        case "queued":
            return qsTr("Queued");
        case "converting":
            return root.conversionDeterminate
                ? qsTr("%1%").arg(Math.round(root.conversionProgress * 100))
                : qsTr("Converting");
        default:
            return qsTr("Checking");
        }
    }
    readonly property string thumbnail: {
        if (root.failed)
            return "";
        // Always show the wallpaper file itself. Swapping to the display-sized
        // playback cache when a card becomes current made the image element
        // unload and reload on every selection, which read as a flicker.
        if (!root.isVideo)
            return String(root.fileUrl);
        return root.videoEntry?.thumbnailStatus === "ready"
            ? String(root.videoEntry.thumbnailSource ?? "") : "";
    }
    readonly property string rank: String(root.position + 1).padStart(2, "0")
    readonly property string caption: {
        const name = Naming.displayName(root.fileName);
        return name.length > 0 ? name : qsTr("Wallpaper");
    }
    // Decode only as many pixels as the card can show on this output. A fixed
    // 1.3x factor wasted memory on 1x screens and was still soft on HiDPI.
    readonly property real imageScale: Math.max(1, Math.min(2,
        Screen.devicePixelRatio || 1)) * 1.05

    // Material 3 tonal elevation: the focused card is one surface step
    // brighter, and the change is continuous while the hand rolls.
    readonly property color cardSurface: root.mixColor(Theme.scheme.surfaceContainerHighest,
        Theme.scheme.surfaceBright, root.focusStrength)
    readonly property color cardWell: Theme.scheme.surfaceContainerLowest
    readonly property real padding: Math.max(5, Math.round(root.width * 0.032))
    readonly property real captionHeight: Math.max(34, Math.round(root.height * 0.125))

    function mixColor(from, to, amount) {
        const t = Math.max(0, Math.min(1, amount));
        return Qt.rgba(from.r + (to.r - from.r) * t,
            from.g + (to.g - from.g) * t,
            from.b + (to.b - from.b) * t,
            from.a + (to.a - from.a) * t);
    }

    // Quick acknowledgement when this card is applied: a short scale pop, a
    // primary ring flash around the art and a springy check badge. The hand
    // stays open after a pick, so the card itself has to confirm the choice.
    function playSelectionPulse(): void {
        if (Motion.reducedMotion)
            return;
        selectionPulse.restart();
    }

    signal activated()
    signal imageFailed()

    Accessible.role: Accessible.Button
    Accessible.name: root.caption
    Accessible.description: root.selectable
        ? qsTr("Apply wallpaper")
        : root.failed ? qsTr("Image unavailable") : WallpaperService.statusText(root.fileUrl)

    // Two offset layers fake a soft Material elevation shadow without a
    // shader effect around every image.
    Rectangle {
        x: 4
        y: 12
        width: root.width - 8
        height: root.height
        radius: 18
        color: Theme.scheme.shadow
        opacity: 0.28 + root.focusStrength * 0.18
    }

    Rectangle {
        x: 1
        y: 5
        width: root.width - 2
        height: root.height
        radius: 17
        color: Theme.scheme.shadow
        opacity: 0.2
    }

    Rectangle {
        id: body

        anchors.fill: parent
        radius: 16
        color: root.cardSurface
        antialiasing: true
    }

    Item {
        id: artWell

        x: root.padding
        y: root.padding
        width: body.width - root.padding * 2
        height: body.height - root.captionHeight - root.padding * 2

        ClippingRectangle {
            anchors.fill: parent
            radius: 10
            color: root.cardWell
            contentUnderBorder: false

            M3Icon {
                anchors.centerIn: parent
                name: root.isVideo ? "movie" : "image"
                size: 24
                color: Theme.scheme.onSurfaceVariant
                opacity: 0.4
            }

            Image {
                id: thumbnail

                anchors.fill: parent
                source: root.thumbnail
                sourceSize: Qt.size(Math.max(1, Math.round(root.width * root.imageScale)),
                    Math.max(1, Math.round(root.height * root.imageScale)))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                opacity: root.selectable && status === Image.Ready ? 1 : 0

                onStatusChanged: {
                    if (status === Image.Error && !root.isVideo && root.thumbnail.length > 0)
                        root.imageFailed();
                }

                Behavior on opacity {
                    NumberAnimation { duration: Motion.scaledDuration(220) }
                }
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.scheme.scrim
                opacity: root.selectable || root.preparing || root.conversionFailed
                    || root.failed ? 0 : 0.5
                visible: opacity > 0
            }

            Loader {
                anchors.fill: parent
                active: root.preparing || root.conversionFailed
                sourceComponent: preparationOverlay
            }

            M3Icon {
                anchors.centerIn: parent
                visible: root.failed
                name: "broken_image"
                size: 28
                color: "white"
                opacity: 0.75
            }

            Rectangle {
                visible: root.isVideo
                anchors {
                    top: parent.top
                    left: parent.left
                    margins: 7
                }
                width: 22
                height: 22
                radius: 11
                color: Qt.rgba(0, 0, 0, 0.55)

                M3Icon {
                    anchors.centerIn: parent
                    name: "movie"
                    size: 13
                    color: "white"
                    filled: true
                }
            }

            Rectangle {
                id: currentBadge

                visible: root.current
                anchors {
                    top: parent.top
                    right: parent.right
                    margins: 7
                }
                width: 22
                height: 22
                radius: 11
                color: Theme.scheme.primary

                M3Icon {
                    anchors.centerIn: parent
                    name: "check"
                    size: 14
                    color: Theme.scheme.onPrimary
                    filled: true
                    weight: 600
                }
            }

            // Ring that flashes once when the card is applied.
            Rectangle {
                id: selectionFlash

                anchors {
                    fill: parent
                    margins: 1
                }
                radius: 9
                color: "transparent"
                border.width: 2
                border.color: Theme.scheme.primary
                opacity: 0
            }
        }
    }

    RowLayout {
        anchors {
            left: body.left
            right: body.right
            bottom: body.bottom
            leftMargin: root.padding + 2
            rightMargin: root.padding + 2
            bottomMargin: Math.max(6, root.padding - 1)
        }
        height: root.captionHeight
        spacing: 7

        M3Text {
            role: Typography.LabelSmall
            text: root.rank
            color: Theme.scheme.primary
            font.weight: Font.Bold
        }

        Rectangle {
            width: 1
            height: 12
            color: Theme.scheme.outlineVariant
            opacity: 0.7
        }

        M3Text {
            Layout.fillWidth: true
            role: Typography.LabelMedium
            text: root.caption
            color: Theme.scheme.onSurface
            font.capitalization: Font.Capitalize
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
    }

    // One acknowledgement animation, shared by every way a card can be picked
    // (click, Enter, IPC). The bounce starts from the current scale so a rapid
    // second pick does not snap back to a stale size.
    ParallelAnimation {
        id: selectionPulse

        SequentialAnimation {
            NumberAnimation {
                target: root
                property: "scale"
                to: 1.045
                duration: Motion.scaledDuration(90)
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "scale"
                to: 1
                duration: Motion.scaledDuration(280)
                easing.type: Easing.OutBack
                easing.overshoot: 1.6
            }
        }

        SequentialAnimation {
            NumberAnimation {
                target: selectionFlash
                property: "opacity"
                from: 0.85
                to: 0
                duration: Motion.scaledDuration(420)
                easing.type: Easing.OutCubic
            }
        }

        SequentialAnimation {
            NumberAnimation {
                target: currentBadge
                property: "scale"
                from: 0.3
                to: 1
                duration: Motion.scaledDuration(300)
                easing.type: Easing.OutBack
                easing.overshoot: 2.2
            }
        }
    }

    HoverHandler {
        id: cardHover

        cursorShape: root.selectable ? Qt.PointingHandCursor : Qt.ForbiddenCursor
    }

    TapHandler {
        enabled: root.selectable
        gesturePolicy: TapHandler.DragThreshold
        onTapped: eventPoint => {
            // A swipe that scrolled the hand must not also apply the card it
            // started on. Only a tap that stayed put activates.
            if (Switcher.isTap(eventPoint.pressPosition.x, eventPoint.pressPosition.y,
                    eventPoint.position.x, eventPoint.position.y, 8))
                root.activated();
        }
    }

    M3ToolTip {
        visible: cardHover.hovered && !root.selectable
        delay: 350
        text: root.failed ? qsTr("Image unavailable") : WallpaperService.statusText(root.fileUrl)
        x: Math.round((root.width - width) / 2)
        y: -height - 8
    }

    Component {
        id: preparationOverlay

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.64)

            Column {
                anchors.centerIn: parent
                width: Math.min(parent.width - 16, 150)
                spacing: 7

                M3Text {
                    width: parent.width
                    text: root.conversionFailed ? qsTr("Unavailable") : root.preparationStatus
                    color: "white"
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }

                M3ProgressBar {
                    width: parent.width
                    visible: root.preparing
                    progress: root.conversionProgress
                    indeterminate: !root.conversionDeterminate
                    color: Theme.scheme.primary
                    trackColor: Qt.rgba(1, 1, 1, 0.18)
                    accessibleLabel: root.preparationStatus
                }

                M3Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.conversionFailed
                    name: "error"
                    size: 24
                    color: "#ffb4ab"
                    filled: true
                }
            }
        }
    }
}
