import QtQuick
import QtQuick.Layouts
import qs.src.design.components
import qs.src.services.weather
import qs.src.app
import qs.src.design

Item {
    id: root

    property var screen: null

    implicitWidth: content.implicitWidth + Metrics.spacingLg
    implicitHeight: 28
    visible: WeatherService.available
    scale: pointer.pressed ? 0.96 : 1
    Accessible.role: Accessible.Button
    Accessible.name: WeatherService.accessibleText

    Behavior on scale {
        NumberAnimation { duration: Motion.durationShort }
    }

    Rectangle {
        anchors.fill: parent
        radius: Metrics.radiusFull
        color: pointer.containsMouse || pointer.pressed
            ? Theme.pillRaised
            : Theme.pillRest

        Behavior on color {
            ColorAnimation { duration: Motion.durationShort }
        }
    }

    RowLayout {
        id: content

        anchors.centerIn: parent
        spacing: Metrics.spacingXs

        Image {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            source: WeatherService.frogIconSource
            sourceSize.width: 40
            sourceSize.height: 40
            fillMode: Image.PreserveAspectFit
            // The condition icon changes as the forecast updates and Qt's SVG
            // cache keeps a surprisingly large raster per entry. The bar icon
            // is tiny, so decode on demand instead of retaining it.
            asynchronous: true
            cache: false
            smooth: true
        }

        M3Text {
            Layout.alignment: Qt.AlignVCenter
            text: WeatherService.temperatureText
            color: Theme.scheme.onSurface
            font.pixelSize: 14
            font.weight: Font.Bold
            verticalAlignment: Text.AlignVCenter
        }
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: SurfaceController.toggle("weather", root.screen, true)
    }
}
