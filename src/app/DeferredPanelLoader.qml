import QtQuick
import Quickshell

// Defers construction of a heavy surface until it is first requested, then
// keeps it mounted through its exit transition and releases it afterwards.
LazyLoader {
    id: panelLoader

    required property bool requested
    property bool retained: false
    property bool presented: false

    active: panelLoader.retained

    function presentAfterConstruction(): void {
        Qt.callLater(() => {
            if (panelLoader.requested && panelLoader.retained)
                panelLoader.presented = true;
        });
    }

    Component.onCompleted: {
        if (panelLoader.requested) {
            panelLoader.retained = true;
            panelLoader.presentAfterConstruction();
        }
    }

    onRequestedChanged: {
        if (panelLoader.requested) {
            const constructing = !panelLoader.retained;
            panelLoader.retained = true;
            if (constructing)
                panelLoader.presentAfterConstruction();
            else
                panelLoader.presented = true;
        } else {
            const wasPresented = panelLoader.presented;
            panelLoader.presented = false;
            // A request can be cancelled before the deferred presentation
            // callback runs. No exit transition will occur in that case.
            if (!wasPresented || panelLoader.item === null)
                panelLoader.retained = false;
        }
    }

    Connections {
        target: panelLoader.item
        ignoreUnknownSignals: true

        function onFullyClosed(): void {
            // Never destroy the panel from inside its animation-finished
            // signal stack. Let Qt settle the animation driver first.
            Qt.callLater(() => {
                if (!panelLoader.requested)
                    panelLoader.retained = false;
            });
        }
    }
}
