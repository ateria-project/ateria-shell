import QtQuick
import qs.src.design

// Elevated content card.
Item {
    id: root

    default property alias cardContent: inner.data

    property int padding: Metrics.lg
    property int cardRadius: Metrics.radiusMd
    property color cardColor: Theme.cardSurface

    M3Surface {
        anchors.fill: parent
        radius: root.cardRadius
        surfaceColor: root.cardColor
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
