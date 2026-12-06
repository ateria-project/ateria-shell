import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import qs.src.features.shared
import qs.src.design.components
import qs.src.features.calendar.components
import qs.src.services.calendar
import qs.src.app
import qs.src.design

TransientPanelWindow {
    id: root

    property date today: new Date()
    property bool autoUpdateToday: true
    property date selectedDate: new Date(today.getFullYear(), today.getMonth(), today.getDate())
    property date displayedMonth: new Date(today.getFullYear(), today.getMonth(), 1)
    property var eventDates: []

    readonly property bool showHolidays: CalendarSettings.showHolidays
    readonly property int panelHeight: 365
    readonly property int sidebarWidth: 190
    // Margins, row gaps, divider, and the Events sidebar. The month grid then
    // gets exactly the width needed for square day cells at this height.
    readonly property int calendarChrome: 12 + 24 + 1 + root.sidebarWidth
    readonly property real calendarGridHeight: root.panelHeight - 28 - 48 - 12 - 20 - 8
    readonly property int panelWidth: Math.ceil((root.calendarGridHeight / 6) * 7
        + root.calendarChrome)
    readonly property real panelX: SurfaceController.anchoredX(
        SurfaceController.anchorXFor("calendar"), root.panelWidth, root.surfaceWidth, 8)
    readonly property var monthEvents: root.buildMonthEvents()
    readonly property var eventsByDate: root.buildEventsByDate()

    property bool eventEditorOpen: false
    property string eventTitleDraft: ""
    property string eventTimeDraft: ""
    property string eventEditorError: ""

    signal settingsRequested()
    signal dateActivated(date value)

    function sameMonth(a, b) {
        return a && b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth();
    }

    function canonicalMonth(value) {
        return new Date(value.getFullYear(), value.getMonth(), 1);
    }

    function navigateMonth(delta) {
        const base = root.canonicalMonth(root.displayedMonth);
        root.displayedMonth = new Date(base.getFullYear(), base.getMonth() + delta, 1);
    }

    function navigateToMonth(value) {
        root.displayedMonth = root.canonicalMonth(value);
    }

    function goToday() {
        const value = new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate());
        root.selectedDate = value;
        root.navigateToMonth(value);
        root.dateActivated(value);
    }

    function ensureHolidays(): void {
        if (root.showHolidays)
            CalendarHolidayService.ensureYear(root.displayedMonth.getFullYear());
    }

    function eventDate(event): var {
        if (!event)
            return null;
        return new Date(Number(event.year), Number(event.month), Number(event.day));
    }

    function buildMonthEvents(): var {
        const result = [];
        if (root.showHolidays) {
            for (const holiday of CalendarHolidayService.holidaysForMonth(
                    root.displayedMonth.getFullYear(), root.displayedMonth.getMonth())) {
                result.push(Object.assign({}, holiday, {
                    "kind": "holiday",
                    "title": String(holiday.name ?? ""),
                    "sourceName": qsTr("Holiday"),
                    "allDay": true,
                    "time": ""
                }));
            }
        }
        for (const event of CalendarLocalEvents.eventsForMonth(
                root.displayedMonth.getFullYear(), root.displayedMonth.getMonth())) {
            result.push(event);
        }

        result.sort((left, right) => {
            if (left.date !== right.date)
                return left.date < right.date ? -1 : 1;
            if (left.allDay !== right.allDay)
                return left.allDay ? -1 : 1;
            if (left.time !== right.time)
                return left.time < right.time ? -1 : 1;
            return String(left.title).localeCompare(String(right.title));
        });
        return result;
    }

    function buildEventsByDate(): var {
        const result = {};
        if (root.showHolidays) {
            for (const key of Object.keys(CalendarHolidayService.holidaysByDate)) {
                const events = CalendarHolidayService.holidaysByDate[key] ?? [];
                result[key] = events.map(holiday => Object.assign({}, holiday, {
                    "kind": "holiday",
                    "title": String(holiday.name ?? ""),
                    "allDay": true,
                    "time": ""
                }));
            }
        }
        for (const key of Object.keys(CalendarLocalEvents.eventsByDate)) {
            if (!result[key])
                result[key] = [];
            for (const event of CalendarLocalEvents.eventsByDate[key])
                result[key].push(event);
        }
        return result;
    }

    function selectEvent(event): void {
        const value = root.eventDate(event);
        if (!value)
            return;
        root.selectedDate = value;
        root.dateActivated(value);
    }

    function toggleEventEditor(): void {
        root.eventEditorOpen = !root.eventEditorOpen;
        root.eventEditorError = "";
        CalendarLocalEvents.clearValidationError();
        if (root.eventEditorOpen) {
            root.eventTitleDraft = "";
            root.eventTimeDraft = "";
            Qt.callLater(() => eventTitleField.forceActiveFocus(Qt.PopupFocusReason));
        }
    }

    function saveEvent(): void {
        if (!CalendarLocalEvents.addEvent(root.eventTitleDraft, root.selectedDate, root.eventTimeDraft)) {
            root.eventEditorError = CalendarLocalEvents.lastError;
            return;
        }
        root.eventEditorOpen = false;
        root.eventEditorError = "";
    }

    open: SurfaceController.calendarOpen
    targetScreen: SurfaceController.calendarScreen
    transitionsEnabled: true
    implicitWidth: root.panelWidth
    implicitHeight: root.panelHeight
    color: "transparent"
    WlrLayershell.exclusiveZone: 0
    WlrLayershell.keyboardFocus: root.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onFullyOpened: {
        root.today = new Date();
        root.ensureHolidays();
    }
    onOpenChanged: {
        if (root.open) {
            root.ensureHolidays();
        } else {
            CalendarLocalEvents.clearValidationError();
        }
    }
    onDisplayedMonthChanged: root.ensureHolidays()
    onTransitionRequested: (entering, generation) => panelTransition.transition(entering, generation)

    Component.onCompleted: root.ensureHolidays()

    Connections {
        target: CalendarSettings

        function onShowHolidaysChanged() {
            if (CalendarSettings.showHolidays)
                root.ensureHolidays();
        }
    }

    // Keep the input surface full-screen while open so clicks outside the
    // panel can dismiss it.
    anchors {
        top: true
        right: true
        bottom: true
        left: true
    }

    DismissibleOverlay {
        excludedItem: panelSurface.presentationItem
        enabled: root.interactive
        onDismissed: SurfaceController.close("calendar")
    }

    Timer {
        interval: 3600000
        repeat: true
        running: root.autoUpdateToday && root.mounted
        onTriggered: root.today = new Date()
    }

    M3Surface {
        id: panelSurface

        width: root.implicitWidth
        height: root.implicitHeight
        radius: 16
        color: Theme.scheme.surfaceContainer

        x: root.panelX
        anchors {
            top: parent.top
            topMargin: 6
        }

        ColumnLayout {
            id: mainLayout

            spacing: 12

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                bottom: parent.bottom
                leftMargin: 6
                rightMargin: 6
                topMargin: 14
                bottomMargin: 14
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 12
                Layout.bottomMargin: 12
                spacing: 8

                Row {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 6

                    M3Text {
                        text: Qt.formatDate(root.displayedMonth, "MMMM")
                        font.pixelSize: 18
                        font.weight: Font.Normal
                    }

                    M3Text {
                        text: Qt.formatDate(root.displayedMonth, "yyyy")
                        font.pixelSize: 18
                        font.weight: Font.Normal
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                M3Button {
                    style: M3Button.Text
                    iconName: "today"
                    iconSize: 20
                    implicitWidth: 36
                    implicitHeight: 36
                    enabled: !root.sameMonth(root.today, root.displayedMonth)
                        || root.selectedDate.getDate() !== root.today.getDate()
                        || root.selectedDate.getMonth() !== root.today.getMonth()
                        || root.selectedDate.getFullYear() !== root.today.getFullYear()
                    contentColor: root.sameMonth(root.today, root.displayedMonth)
                        ? Theme.scheme.onSurfaceVariant : Theme.scheme.onSurface
                    Accessible.name: "Go to today"
                    onClicked: root.goToday()
                }

                M3Button {
                    style: M3Button.Text
                    iconName: "expand_less"
                    iconSize: 20
                    implicitWidth: 36
                    implicitHeight: 36
                    contentColor: Theme.scheme.onSurface
                    Accessible.name: "Previous month"
                    onClicked: root.navigateMonth(-1)
                }

                M3Button {
                    style: M3Button.Text
                    iconName: "expand_more"
                    iconSize: 20
                    implicitWidth: 36
                    implicitHeight: 36
                    contentColor: Theme.scheme.onSurface
                    Accessible.name: "Next month"
                    onClicked: root.navigateMonth(1)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    Row {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 20
                        height: 20

                        Repeater {
                            model: ["S", "M", "T", "W", "T", "F", "S"]

                            delegate: Item {
                                width: parent.width / 7
                                height: 20

                                M3Text {
                                    anchors.centerIn: parent
                                    text: modelData
                                    color: Theme.scheme.onSurfaceVariant
                                    opacity: 0.72
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        CalendarMonth {
                            anchors.fill: parent
                            monthDate: root.displayedMonth
                            selectedDate: root.selectedDate
                            today: root.today
                            eventDates: root.eventDates
                            eventsByDate: root.eventsByDate
                            onDateClicked: function(value) {
                                root.selectedDate = value;
                                root.dateActivated(value);
                                if (!root.sameMonth(value, root.displayedMonth))
                                    root.navigateToMonth(value);
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    color: Theme.scheme.outlineVariant
                    opacity: 0.45
                }

                ColumnLayout {
                    id: holidaySidebar

                    Layout.preferredWidth: root.sidebarWidth
                    Layout.fillHeight: true
                    // Keep the empty state under the header instead of letting
                    // RowLayout center a short sidebar vertically.
                    Layout.alignment: Qt.AlignTop
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        M3Text {
                            Layout.fillWidth: true
                            text: qsTr("Events")
                            color: Theme.scheme.onSurface
                            font.pixelSize: 16
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        M3Button {
                            style: M3Button.Text
                            iconName: root.eventEditorOpen ? "close" : "add"
                            iconSize: 20
                            implicitWidth: 32
                            implicitHeight: 32
                            enabled: CalendarLocalEvents.loaded
                            Accessible.name: root.eventEditorOpen ? qsTr("Cancel event") : qsTr("Add event")
                            onClicked: root.toggleEventEditor()
                        }
                    }

                    ColumnLayout {
                        visible: root.eventEditorOpen
                        Layout.fillWidth: true
                        spacing: 4

                        M3Text {
                            Layout.fillWidth: true
                            text: qsTr("New event · %1").arg(Qt.formatDate(root.selectedDate, "ddd, MMM d"))
                            color: Theme.scheme.onSurfaceVariant
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }

                        M3TextField {
                            id: eventTitleField

                            Layout.fillWidth: true
                            implicitHeight: 36
                            placeholderText: qsTr("Event title")
                            text: root.eventTitleDraft
                            onTextEdited: root.eventTitleDraft = text
                            Keys.onReturnPressed: root.saveEvent()
                            Keys.onEnterPressed: root.saveEvent()
                        }

                        M3TextField {
                            Layout.fillWidth: true
                            implicitHeight: 36
                            placeholderText: qsTr("Time (optional, HH:mm)")
                            text: root.eventTimeDraft
                            onTextEdited: root.eventTimeDraft = text
                            Keys.onReturnPressed: root.saveEvent()
                            Keys.onEnterPressed: root.saveEvent()
                        }

                        RowLayout {
                            Layout.fillWidth: true

                            M3Button {
                                Layout.fillWidth: true
                                implicitHeight: 36
                                style: M3Button.Filled
                                text: qsTr("Save")
                                onClicked: root.saveEvent()
                            }

                            M3Button {
                                Layout.fillWidth: true
                                implicitHeight: 36
                                style: M3Button.Tonal
                                text: qsTr("Cancel")
                                onClicked: root.toggleEventEditor()
                            }
                        }

                        M3Text {
                            visible: root.eventEditorError.length > 0
                            Layout.fillWidth: true
                            text: root.eventEditorError
                            color: Theme.scheme.error
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                        }
                    }

                    M3ListView {
                        id: eventList

                        readonly property bool scrollable: contentHeight > height

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: root.monthEvents.length > 0
                        model: root.monthEvents
                        spacing: 4
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Item {
                            required property var modelData

                            width: eventList.width - (eventList.scrollable
                                ? Metrics.spacingSm + Metrics.spacingXs : 0)
                            height: 46

                            Rectangle {
                                anchors.fill: parent
                                radius: Metrics.radiusSm
                                color: eventMouse.containsMouse
                                    ? Theme.scheme.surfaceContainerHigh : "transparent"

                                Behavior on color {
                                    ColorAnimation { duration: Motion.durationShort }
                                }
                            }

                            Rectangle {
                                width: 2.5
                                height: 28
                                radius: 1.5
                                anchors {
                                    left: parent.left
                                    verticalCenter: parent.verticalCenter
                                }
                                color: modelData.kind === "local"
                                    ? Theme.scheme.tertiary : Theme.scheme.primary
                            }

                            Column {
                                anchors {
                                    left: parent.left
                                    right: deleteButton.visible ? deleteButton.left : parent.right
                                    verticalCenter: parent.verticalCenter
                                    leftMargin: 13
                                    rightMargin: 4
                                }
                                spacing: 1

                                Row {
                                    width: parent.width
                                    spacing: 4

                                    M3Text {
                                        text: Qt.formatDate(root.eventDate(modelData), "ddd, MMM d")
                                        color: Theme.scheme.onSurfaceVariant
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                    }

                                    M3Text {
                                        text: modelData.allDay ? qsTr("All day") : String(modelData.time)
                                        color: Theme.scheme.onSurfaceVariant
                                        font.pixelSize: 11
                                        opacity: 0.8
                                    }
                                }

                                M3Text {
                                    width: parent.width
                                    text: String(modelData.title ?? modelData.name ?? "")
                                    color: Theme.scheme.onSurface
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                }
                            }

                            MouseArea {
                                id: eventMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectEvent(modelData)
                            }

                            M3Button {
                                id: deleteButton

                                visible: modelData.kind === "local"
                                style: M3Button.Text
                                iconName: "delete"
                                iconSize: 16
                                implicitWidth: 28
                                implicitHeight: 28
                                z: 2
                                anchors {
                                    right: parent.right
                                    rightMargin: 2
                                    verticalCenter: parent.verticalCenter
                                }
                                Accessible.name: qsTr("Delete %1").arg(String(modelData.title ?? ""))
                                onClicked: CalendarLocalEvents.removeEvent(modelData.id)
                            }
                        }
                    }

                    M3Text {
                        visible: (CalendarHolidayService.loading || !CalendarLocalEvents.loaded)
                            && root.monthEvents.length === 0
                        Layout.fillWidth: true
                        text: qsTr("Loading events…")
                        color: Theme.scheme.onSurfaceVariant
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                    }

                    M3Text {
                        visible: !CalendarHolidayService.loading
                            && CalendarLocalEvents.loaded
                            && CalendarHolidayService.lastError.length === 0
                            && (CalendarLocalEvents.lastError.length === 0
                                || CalendarLocalEvents.lastErrorIsValidation)
                            && root.monthEvents.length === 0
                        Layout.fillWidth: true
                        text: qsTr("No events this month.")
                        color: Theme.scheme.onSurfaceVariant
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                    }

                    M3Text {
                        visible: CalendarHolidayService.lastError.length > 0
                        Layout.fillWidth: true
                        text: CalendarHolidayService.lastError
                        color: Theme.scheme.error
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                    }

                    M3Text {
                        visible: CalendarLocalEvents.lastError.length > 0
                            && !CalendarLocalEvents.lastErrorIsValidation
                        Layout.fillWidth: true
                        text: CalendarLocalEvents.lastError
                        color: Theme.scheme.error
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                    }

                    M3Button {
                        visible: CalendarHolidayService.lastError.length > 0
                        Layout.alignment: Qt.AlignHCenter
                        style: M3Button.Text
                        text: qsTr("Retry")
                        onClicked: CalendarHolidayService.retry()
                    }
                }
            }
        }
    }

    SlideTransition {
        id: panelTransition

        target: panelSurface.presentationItem
        hiddenOffsetY: -(panelSurface.height + panelSurface.anchors.topMargin + 5)
        onTransitionFinished: generation => root.completeTransition(generation)
    }
}
