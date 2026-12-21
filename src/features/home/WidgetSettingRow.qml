pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.src.design
import qs.src.design.components

// One configurable option of a widget instance, rendered from the registry's
// setting metadata. Reads/writes HomeService so the desktop and this sheet
// never hold separate copies.
Rectangle {
    id: root

    required property var entry

    // Supplied by the configure sheet; the row itself stays service-free so
    // it can be exercised by qmltestrunner.
    property var currentValue: root.entry ? root.entry.defaultValue : undefined
    readonly property string type: String(root.entry.type ?? "string")
    readonly property bool isBool: root.type === "bool"
    readonly property bool isEnum: root.type === "enum"
    readonly property bool isNumber: root.type === "int" || root.type === "real"
    readonly property bool isText: root.type === "string" || root.type === "color"

    property string draft: String(root.currentValue ?? "")

    signal valueEdited(string key, var value)

    implicitHeight: content.implicitHeight + Metrics.lg * 2
    radius: Metrics.radiusMd
    color: Theme.colors.surfaceContainerLow

    function commit(value): void {
        root.valueEdited(root.entry.key, value);
    }

    onCurrentValueChanged: {
        if (!textInput.activeFocus)
            root.draft = String(root.currentValue ?? "");
    }

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Metrics.lg
        spacing: Metrics.sm

        RowLayout {
            Layout.fillWidth: true
            spacing: Metrics.md

            M3Text {
                Layout.fillWidth: true
                text: String(root.entry.label ?? root.entry.key)
                font.pixelSize: 15
                font.weight: Font.Medium
                wrapMode: Text.Wrap
            }

            M3Switch {
                objectName: "settingSwitch"
                visible: root.isBool
                checked: String(root.currentValue ?? root.entry.defaultValue) === "true"
                accessibleLabel: String(root.entry.label ?? root.entry.key)
                onToggled: {
                    const current = String(root.currentValue ?? root.entry.defaultValue) === "true";
                    if (checked !== current)
                        root.commit(checked);
                }
            }

            Loader {
                visible: root.isEnum || root.isNumber
                sourceComponent: root.isEnum ? enumEditor : (root.type === "int" ? intEditor : realEditor)
            }
        }

        M3OutlinedTextField {
            id: textInput

            Layout.fillWidth: true
            visible: root.isText
            text: root.draft
            placeholderText: String(root.entry.defaultValue ?? "")
            accessibleLabel: String(root.entry.label ?? root.entry.key)
            onTextEdited: root.draft = text
            onEditingFinished: root.commit(root.draft)
            Keys.onReturnPressed: event => {
                root.commit(root.draft);
                event.accepted = true;
            }
            Keys.onEscapePressed: event => {
                root.draft = String(root.currentValue ?? "");
                textInput.focus = false;
                event.accepted = true;
            }
        }
    }

    Component {
        id: enumEditor

        M3ComboBox {
            readonly property var options: root.entry.options ?? []

            objectName: "settingCombo"
            implicitWidth: 180
            model: options
            textRole: "label"
            valueRole: "id"
            currentIndex: options.findIndex(option => option.id === String(root.currentValue))
            accessibleLabel: String(root.entry.label ?? root.entry.key)
            onActivated: index => {
                if (index >= 0 && index < options.length)
                    root.commit(options[index].id);
            }
        }
    }

    Component {
        id: intEditor

        M3NumberField {
            value: Number(root.currentValue ?? root.entry.defaultValue ?? 0)
            from: Number.isFinite(root.entry.minimum) ? root.entry.minimum : -Number.MAX_VALUE
            to: Number.isFinite(root.entry.maximum) ? root.entry.maximum : Number.MAX_VALUE
            stepSize: Number.isFinite(root.entry.stepSize) ? root.entry.stepSize : 1
            decimals: 0
            accessibleName: String(root.entry.label ?? root.entry.key)
            onValueModified: value => root.commit(value)
        }
    }

    Component {
        id: realEditor

        M3NumberField {
            value: Number(root.currentValue ?? root.entry.defaultValue ?? 0)
            from: Number.isFinite(root.entry.minimum) ? root.entry.minimum : -Number.MAX_VALUE
            to: Number.isFinite(root.entry.maximum) ? root.entry.maximum : Number.MAX_VALUE
            stepSize: Number.isFinite(root.entry.stepSize) ? root.entry.stepSize : 0.1
            decimals: 2
            accessibleName: String(root.entry.label ?? root.entry.key)
            onValueModified: value => root.commit(value)
        }
    }
}
