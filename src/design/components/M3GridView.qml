import QtQuick
import QtQuick.Controls
import qs.src.design

// GridView with the shell's thin scrollbar attached.
GridView {
    id: root

    property int scrollBarPolicy: root.contentHeight > root.height
        ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff

    ScrollBar.vertical: M3ScrollBar {
        policy: root.scrollBarPolicy
    }
}
