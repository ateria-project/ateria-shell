import QtQuick

// Metadata for one widget kind. The registry owns the list; instances store
// only the type id, so a widget can be added or removed without touching
// persisted layouts.
QtObject {
    id: root

    required property string type
    required property string name
    required property Component content

    property string description: ""
    property string icon: "widgets"
    property int defaultWidth: 3
    property int defaultHeight: 2
    property int minWidth: 2
    property int minHeight: 1
    property int maxWidth: 6
    property int maxHeight: 4
    // Per-widget options rendered by the configure sheet. Each entry is
    // { key, label, type: "bool" | "enum" | "int", options?, minimum?,
    // maximum?, defaultValue }.
    property var settings: []

    readonly property var defaultSize: ({ w: root.defaultWidth, h: root.defaultHeight })
    readonly property var minSize: ({ w: root.minWidth, h: root.minHeight })
    readonly property var maxSize: ({ w: root.maxWidth, h: root.maxHeight })
}
