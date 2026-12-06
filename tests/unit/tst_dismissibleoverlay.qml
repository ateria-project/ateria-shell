import QtQuick
import QtTest
import "../../src/features/shared"

Item {
    id: root
    width: 300
    height: 300

    DismissibleOverlay {
        id: overlay

        excludedItem: visiblePanel
        additionalExcludedItems: [hiddenCard]
    }

    Rectangle {
        id: visiblePanel
        x: 20
        y: 20
        width: 100
        height: 100
    }

    Rectangle {
        id: hiddenHost
        x: 160
        y: 160
        width: 100
        height: 100
        visible: false

        Rectangle {
            id: hiddenCard
            anchors.fill: parent
        }
    }

    TestCase {
        name: "DismissibleOverlay"
        when: windowShown

        function test_hiddenAdditionalItemIsNotExcluded() {
            verify(overlay.isEffectivelyVisible(visiblePanel));
            verify(!overlay.isEffectivelyVisible(hiddenCard));
            verify(overlay.containsPointer(visiblePanel, { x: 40, y: 40 }));
            verify(!overlay.containsPointer(hiddenCard, { x: 200, y: 200 }));
        }
    }
}
