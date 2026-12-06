import QtQuick

// A single settings key. Bindings read `value` directly, so a change to one
// key only invalidates the bindings that actually use that key.
QtObject {
    id: key

    property string namespace: ""
    property string name: ""
    property var definition: null
    property var value: undefined

    signal changed()

    onValueChanged: key.changed()
}
