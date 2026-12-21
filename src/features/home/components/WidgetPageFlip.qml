import QtQuick

// Horizontal card flip used by the notes and todo widgets to switch between
// their list and editor pages. Ported from end4's FlipCard.
Item {
    id: root

    signal flipped()

    function flip(): void {
        flipAnim.start();
    }

    transform: Scale {
        id: flipScale

        origin.x: root.width / 2
        origin.y: root.height / 2
        xScale: 1
    }

    SequentialAnimation {
        id: flipAnim

        NumberAnimation {
            target: flipScale
            property: "xScale"
            to: 0
            duration: 150
            easing.type: Easing.InQuad
        }

        ScriptAction { script: root.flipped() }

        NumberAnimation {
            target: flipScale
            property: "xScale"
            to: 1
            duration: 150
            easing.type: Easing.OutQuad
        }
    }
}
