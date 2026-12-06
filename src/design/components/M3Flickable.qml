import QtQuick
import QtQuick.Controls
import qs.src.design

// Flickable with the shell's thin scrollbar attached. Features use this
// instead of importing QtQuick.Controls just to attach a ScrollBar.
Flickable {
    id: root

    property int scrollBarPolicy: root.contentHeight > root.height
        ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff

    ScrollBar.vertical: M3ScrollBar {
        policy: root.scrollBarPolicy
    }
}
