import QtQuick
import qs.src.design
import qs.src.design.components
import "../components"

// Icon centred inside a Material shape, used by the resource/user cards.
MaterialShape {
    id: root

    property alias filled: symbol.filled
    property alias symbolName: symbol.name
    property alias iconSize: symbol.size
    property alias symbolColor: symbol.color
    property real padding: 6
    property string wrappedShape: "Clover4Leaf"

    color: Theme.colors.secondaryContainer
    symbolColor: Theme.colors.onSecondaryContainer
    shapeName: root.wrappedShape
    implicitSize: Math.max(symbol.implicitWidth, symbol.implicitHeight) + padding * 2

    M3Icon {
        id: symbol

        anchors.centerIn: parent
    }
}
