import QtQuick
import QtQuick.Controls

// Design-system boundary around Popup for the ported pages. The common close
// policy lives here so feature code never needs to reference Controls enums.
Popup {
    id: root

    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
}
