import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Widgets
import qs.src.design.components
import qs.src.services.weather
import qs.src.design

ClippingRectangle {
    id: root

    property bool active: true

    readonly property bool lightScene: WeatherService.displayIsDay
    readonly property color textColor: root.lightScene ? "#1d2940" : "#f4f6fa"
    readonly property color precipitationColor: "#4285f4"
    readonly property real sceneHeight: root.width * 211 / 1280
    readonly property string artworkSource: root.active ? WeatherService.displayFrogImage : ""
    readonly property int artworkDay: WeatherService.selectedDay

    // Daytime scenes are drawn with dark text, but some artwork (notably
    // thunderstorms) still ships a dark sky. Lift those skies so the text
    // keeps a readable contrast instead of sinking into the backdrop.
    readonly property color sceneSkyColor: WeatherService.displayFrogSkyColor
    readonly property real sceneSkyLuminance: {
        const sky = root.sceneSkyColor;
        return 0.2126 * sky.r + 0.7152 * sky.g + 0.0722 * sky.b;
    }
    readonly property real skyLift: root.lightScene ? Math.max(0, Math.min(0.3, 0.55 - root.sceneSkyLuminance)) : 0
    readonly property color liftColor: Qt.rgba(Math.min(1, root.sceneSkyColor.r + root.skyLift),
                                               Math.min(1, root.sceneSkyColor.g + root.skyLift),
                                               Math.min(1, root.sceneSkyColor.b + root.skyLift),
                                               root.sceneSkyColor.a)

    implicitHeight: contentLayout.implicitHeight + root.sceneHeight + Metrics.spacingLg
    radius: Metrics.radiusLg
    color: root.liftColor

    onArtworkSourceChanged: artworkTransition.restart()
    onArtworkDayChanged: artworkTransition.restart()

    Behavior on color {
        ColorAnimation {
            duration: Motion.durationExpressiveSlowEffects
            easing.type: Motion.easingExpressiveSlowEffects
            easing.bezierCurve: Motion.expressiveSlowEffectsCurve
        }
    }

    ParallelAnimation {
        id: artworkTransition

        NumberAnimation {
            target: artwork
            property: "opacity"
            from: 0.55
            to: 1
            duration: Motion.durationExpressiveSlowEffects
            easing.type: Motion.easingExpressiveSlowEffects
            easing.bezierCurve: Motion.expressiveSlowEffectsCurve
        }

        NumberAnimation {
            target: artwork
            property: "scale"
            from: 1.015
            to: 1
            duration: Motion.durationExpressiveFastSpatial
            easing.type: Motion.easingExpressiveSpatial
            easing.bezierCurve: Motion.expressiveGentleSpatialCurve
        }
    }

    Item {
        id: artwork

        anchors.fill: parent
        transformOrigin: Item.Center

    Image {
        id: skySource

        anchors.fill: parent
        visible: false
        source: root.artworkSource
        sourceSize.width: Math.max(1, Math.ceil(root.width))
        sourceSize.height: Math.max(1, Math.ceil(root.height))
        sourceClipRect: Qt.rect(0, 16, 1280, 60)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        smooth: true
    }

    MultiEffect {
        anchors.fill: parent
        source: skySource
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1.0
        blurMax: 48
        saturation: 0.0
        brightness: root.skyLift

        Behavior on brightness {
            NumberAnimation {
                duration: Motion.durationExpressiveSlowEffects
                easing.type: Motion.easingExpressiveSlowEffects
                easing.bezierCurve: Motion.expressiveSlowEffectsCurve
            }
        }
    }

    Image {
        id: sceneImage

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: root.sceneHeight
        source: root.artworkSource
        sourceSize.width: Math.max(1, Math.ceil(root.width))
        sourceSize.height: Math.max(1, Math.ceil(root.sceneHeight))
        fillMode: Image.Stretch
        asynchronous: true
        cache: true
        smooth: true
        visible: false
        onStatusChanged: {
            if (status === Image.Ready)
                sceneTexture.scheduleUpdate();
        }
        onWidthChanged: sceneTexture.scheduleUpdate()
        onHeightChanged: sceneTexture.scheduleUpdate()
    }

    Rectangle {
        id: sceneMask

        anchors.fill: sceneImage
        visible: false
        onWidthChanged: sceneMaskTexture.scheduleUpdate()
        onHeightChanged: sceneMaskTexture.scheduleUpdate()

        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.55; color: "white" }
            GradientStop { position: 1.0; color: "white" }
        }
    }

    ShaderEffectSource {
        id: sceneTexture

        anchors.fill: sceneImage
        sourceItem: sceneImage
        hideSource: true
        live: false
        smooth: true
    }

    ShaderEffectSource {
        id: sceneMaskTexture

        anchors.fill: sceneMask
        sourceItem: sceneMask
        hideSource: true
        live: false
        smooth: true
    }

    MultiEffect {
        anchors.fill: sceneImage
        source: sceneTexture
        maskEnabled: true
        maskSource: sceneMaskTexture
    }
    }

    ColumnLayout {
        id: contentLayout

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            leftMargin: Metrics.spacingXl
            rightMargin: Metrics.spacingXl
            topMargin: Metrics.spacingLg
        }
        spacing: Metrics.spacingMd

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Metrics.spacingXs

            RowLayout {
                Layout.fillWidth: true
                spacing: Metrics.spacingSm

                M3Text {
                    Layout.fillWidth: true
                    text: WeatherService.displayDayLabel
                    color: root.textColor
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                M3Text {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    visible: WeatherService.resolvedLocationName.length > 0
                    text: WeatherService.resolvedLocationName
                    color: root.textColor
                    opacity: 0.82
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Metrics.spacingSm

                M3Text {
                    text: WeatherService.displayTemperatureText
                    color: root.textColor
                    font.pixelSize: 64
                    font.weight: Font.Medium
                }

                Image {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: Metrics.spacingXl * 2
                    Layout.preferredHeight: Metrics.spacingXl * 2
                    source: WeatherService.displayIconSource
                    sourceSize.width: 96
                    sourceSize.height: 96
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                    smooth: true
                }

                Item {
                    Layout.fillWidth: true
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Metrics.spacingXs

                    M3Text {
                        Layout.alignment: Qt.AlignRight
                        text: WeatherService.displayConditionText
                        color: root.textColor
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        horizontalAlignment: Text.AlignRight
                    }

                    M3Text {
                        Layout.alignment: Qt.AlignRight
                        visible: WeatherService.displayFeelsLikeText.length > 0
                        text: qsTr("Feels like %1").arg(WeatherService.displayFeelsLikeText)
                        color: root.textColor
                        opacity: 0.9
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }

        Row {
            id: hourlyRow

            Layout.fillWidth: true
            Layout.topMargin: Metrics.spacingSm

            Repeater {
                model: WeatherService.displayHourly

                delegate: Column {
                    required property var modelData

                    width: hourlyRow.width / Math.max(1, WeatherService.displayHourly.length)
                    spacing: Metrics.spacingXs

                    M3Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: qsTr("%1°").arg(Math.round(modelData.temperature))
                        color: root.textColor
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }

                    M3Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        // Google only surfaces a precipitation chance when the
                        // hour actually forecasts precipitation and the chance
                        // is meaningful, not for every nonzero probability.
                        text: modelData.precipitation >= 10 && WeatherService.isPrecipitationCode(modelData.code) ? qsTr("%1%").arg(Math.round(modelData.precipitation)) : " "
                        color: root.precipitationColor
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Metrics.spacingXl + Metrics.spacingSm
                        height: Metrics.spacingXl + Metrics.spacingSm
                        source: WeatherService.iconSourceFor(modelData.code, modelData.isDay)
                        sourceSize.width: 64
                        sourceSize.height: 64
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        smooth: true
                    }

                    M3Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.label
                        color: root.textColor
                        opacity: 0.85
                        font.pixelSize: 11
                    }
                }
            }
        }
    }

    Item {
        id: statusOverlay

        anchors.fill: parent
        visible: !WeatherService.hasData
        z: 5

        MouseArea {
            anchors.fill: parent
            enabled: WeatherService.lastError.length > 0
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: WeatherService.refresh()
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Metrics.spacingXs

            M3Text {
                Layout.alignment: Qt.AlignHCenter
                text: WeatherService.lastError.length > 0 ? qsTr("Weather unavailable") : qsTr("Loading weather…")
                color: root.textColor
                font.pixelSize: 16
                font.weight: Font.Medium
            }

            M3Text {
                Layout.alignment: Qt.AlignHCenter
                visible: WeatherService.lastError.length > 0
                text: qsTr("Tap to retry")
                color: root.textColor
                opacity: 0.75
                font.pixelSize: 12
            }
        }
    }
}
