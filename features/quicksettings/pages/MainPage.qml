import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.features.quicksettings.components
import qs.features.quicksettings.tiles
import qs.platform.audio
import qs.platform.bluetooth
import qs.platform.display
import qs.platform.network
import qs.platform.notifications
import qs.platform.power
import qs.platform.screenrecording
import Quickshell.Services.UPower
import qs.shell
import qs.theme

M3Panel {
    id: root

    property var controller: null

    implicitWidth: 396
    implicitHeight: mainLayout.implicitHeight + 32

    ColumnLayout {
        id: mainLayout

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            leftMargin: 16
            rightMargin: 16
            topMargin: 16
            bottomMargin: 16
        }

        spacing: 24

        // Quicksettings buttons
        GridLayout {
            id: tileGrid

            columns: 2
            rowSpacing: 8
            columnSpacing: 8

            QuickSettingsTile {
                active: NetworkService.wifiEnabled
                iconName: NetworkService.wifiIconName
                title: "Wi-Fi"
                subtitle: NetworkService.wifiStatusText
                showDetails: true
                Layout.fillWidth: true
                onClicked: {
                    if (root.controller)
                        root.controller.pushPage("wifi");
                }
            }

            QuickSettingsTile {
                active: ScreenRecorderService.recording || ScreenRecorderService.starting
                iconName: ScreenRecorderService.recording ? "stop_circle" : "screen_record"
                title: ScreenRecorderService.recording ? "Recording" : "Screen record"
                subtitle: {
                    if (ScreenRecorderService.stopping)
                        return "Saving…";
                    if (ScreenRecorderService.recording)
                        return ScreenRecorderService.elapsedText;
                    if (ScreenRecorderService.starting)
                        return "Starting…";
                    if (ScreenRecorderService.lastError.length > 0)
                        return "Failed";
                    return "Ready";
                }
                showDetails: false
                tabularSubtitle: true
                Layout.fillWidth: true
                onClicked: {
                    if (ScreenRecorderService.recording) {
                        ScreenRecorderService.stop();
                        return;
                    }

                    if (ScreenRecorderService.start(root.controller?.screen?.name ?? ""))
                        SurfaceController.closeQuickSettings();
                }
            }

            QuickSettingsTile {
                active: BluetoothService.enabled
                iconName: BluetoothService.iconName
                title: "Bluetooth"
                subtitle: BluetoothService.statusText
                showDetails: true
                Layout.fillWidth: true
                onClicked: {
                    if (root.controller)
                        root.controller.pushPage("bluetooth");
                }
            }

            QuickSettingsTile {
                active: NotificationService.doNotDisturb
                iconName: "do_not_disturb_on"
                title: "Do Not Disturb"
                subtitle: NotificationService.doNotDisturb ? "On" : "Off"
                showDetails: false
                Layout.fillWidth: true
                onClicked: NotificationService.toggleDoNotDisturb()
            }
        }

        // Volume and brightness slider area
        ColumnLayout {
            spacing: 8

            RowLayout {
                spacing: 32

                M3Slider {
                    iconName: AudioService.outputIconName
                    iconFilled: false
                    iconSize: 24

                    from: 0
                    to: AudioService.maxOutputVolume
                    value: AudioService.outputVolume

                    live: true

                    Layout.fillWidth: true

                    onValueChangeRequested: requestedValue => AudioService.setOutputVolume(requestedValue)
                }

                M3Button {
                    iconName: "chevron_right"
                    iconSize: 24

                    style: M3Button.Text
                    onClicked: {
                        if (root.controller)
                            root.controller.pushPage("audio");
                    }
                }
            }

            RowLayout {
                spacing: 32

                M3Slider {
                    iconName: "brightness_7"
                    iconFilled: false
                    iconSize: 24

                    from: 0
                    to: 1
                    value: {
                        return BrightnessService.brightnessForScreen(root.controller?.screen ?? null);
                    }

                    live: true

                    Layout.fillWidth: true

                    onValueChangeRequested: requestedValue => BrightnessService.setScreenBrightness(root.controller?.screen ?? null, requestedValue)
                }

                M3Button {
                    iconName: "chevron_right"
                    iconSize: 24

                    style: M3Button.Text
                    onClicked: {
                        if (root.controller)
                            root.controller.pushPage("brightness");
                    }
                }
            }
        }

        // Footer
        RowLayout {
            spacing: 8

            M3Button {
                id: powerButton

                iconName: "power_settings_new"
                iconSize: 22

                style: M3Button.Tonal
                containerColor: Theme.scheme.surfaceContainerHighest
                contentColor: Theme.scheme.onSurfaceVariant
                Accessible.name: "Power menu"

                onClicked: powerMenu.open()

                Popup {
                    id: powerMenu

                    x: 0
                    y: -implicitHeight - Metrics.spacingSm
                    width: 176
                    height: implicitHeight
                    implicitHeight: powerMenuCard.implicitHeight
                    padding: 0
                    modal: true
                    dim: false
                    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

                    // The popup's own enter transition finalizes with a
                    // reposition() call, which nudged the card by a pixel when
                    // the animation ended. Let the popup open immediately and
                    // animate the card through Behaviors instead, so positioning
                    // settles at the start (while it is still nearly invisible)
                    // rather than after the animation.
                    exit: Transition {
                        PauseAnimation {
                            duration: Motion.durationShort
                        }
                    }

                    background: Item {}

                    contentItem: Item {
                        id: powerMenuCard

                        implicitHeight: powerMenuContent.implicitHeight + 2 * Metrics.spacingXs
                        transformOrigin: Item.BottomLeft
                        opacity: powerMenu.opened ? 1 : 0
                        scale: powerMenu.opened ? 1 : 0.92

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Motion.durationShort
                                easing.type: Easing.OutCubic
                            }
                        }

                        Behavior on scale {
                            enabled: !Motion.reducedMotion

                            NumberAnimation {
                                duration: Motion.durationExpressiveFastSpatial
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Motion.expressiveGentleSpatialCurve
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: Metrics.radiusSm
                            color: Theme.scheme.surfaceContainerHigh
                        }

                        ColumnLayout {
                            id: powerMenuContent

                            anchors {
                                fill: parent
                                margins: Metrics.spacingXs
                            }
                            spacing: 0

                            PowerMenuItem {
                                label: "Lock"
                                menuIcon: "lock"
                                onActivated: {
                                    powerMenu.close();
                                    PowerService.lock();
                                }
                                Layout.fillWidth: true
                            }

                            PowerMenuItem {
                                label: "Suspend"
                                menuIcon: "bedtime"
                                onActivated: {
                                    powerMenu.close();
                                    PowerService.suspend();
                                }
                                Layout.fillWidth: true
                            }

                            PowerMenuItem {
                                label: "Reboot"
                                menuIcon: "restart_alt"
                                onActivated: {
                                    powerMenu.close();
                                    PowerService.reboot();
                                }
                                Layout.fillWidth: true
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.topMargin: 2
                                Layout.bottomMargin: 2
                                Layout.preferredHeight: 1
                                color: Theme.scheme.outlineVariant
                                opacity: 0.5
                            }

                            PowerMenuItem {
                                label: "Shutdown"
                                menuIcon: "power_settings_new"
                                itemColor: Theme.scheme.error
                                onActivated: {
                                    powerMenu.close();
                                    PowerService.shutdown();
                                }
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }

            M3Button {
                iconName: {
                    switch (PowerService.powerProfile) {
                    case PowerProfile.Performance:
                        return "speed";
                    case PowerProfile.PowerSaver:
                        return "energy_savings_leaf";
                    default:
                        return "balance";
                    }
                }
                iconSize: 18
                text: PowerService.powerProfileName

                Layout.preferredHeight: 34
                Layout.preferredWidth: implicitWidth

                style: M3Button.Tonal
                containerColor: Theme.scheme.surfaceContainerHighest
                contentColor: Theme.scheme.onSurfaceVariant

                onClicked: PowerService.cyclePowerProfile()
            }

            Item {
                Layout.fillWidth: true
            }

            M3Text {
                text: {
                    if (!PowerService.hasBattery)
                        return "AC Power";

                    const pct = `${PowerService.percentageRounded}%`;

                    if (PowerService.fullyCharged)
                        return `Fully charged`;

                    if (PowerService.charging) {
                        if (PowerService.timeRemainingText.length > 0)
                            return `${pct} \u00B7 ${PowerService.timeRemainingText} until full`;
                        return `${pct} \u00B7 Charging`;
                    }

                    if (PowerService.discharging) {
                        if (PowerService.timeRemainingText.length > 0)
                            return `${pct} \u00B7 ${PowerService.timeRemainingText} left`;
                        return `${pct} \u00B7 Discharging`;
                    }

                    return `${pct} \u00B7 ${PowerService.stateText}`;
                }
                font.weight: Font.Medium
                font.pixelSize: 13
                color: Theme.scheme.onSurfaceVariant
            }

            M3Button {
                Layout.leftMargin: 8
                iconName: "settings"
                iconSize: 22

                style: M3Button.Tonal
                containerColor: Theme.scheme.surfaceContainerHighest
                contentColor: Theme.scheme.onSurfaceVariant
                Accessible.name: qsTr("Open settings")
                onClicked: SurfaceController.openSettings(root.controller?.screen ?? null)
            }
        }
    }

    component PowerMenuItem: AbstractButton {
        id: menuItem

        property string label: ""
        property string menuIcon: ""
        property color itemColor: Theme.scheme.onSurfaceVariant

        signal activated

        implicitHeight: 34
        Layout.fillWidth: true
        padding: 0
        hoverEnabled: true
        Accessible.name: menuItem.label

        background: Rectangle {
            radius: Metrics.radiusSm
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: menuItem.itemColor
                opacity: {
                    if (menuItem.down)
                        return Theme.statePressedOpacity;
                    if (menuItem.hovered)
                        return Theme.stateHoverOpacity;
                    if (menuItem.visualFocus)
                        return Theme.stateFocusOpacity;
                    return 0;
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Motion.durationShort
                        easing.type: Motion.easingStandard
                        easing.bezierCurve: Motion.standardCurve
                    }
                }
            }
        }

        contentItem: RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Metrics.spacingSm
            anchors.rightMargin: Metrics.spacingSm
            spacing: Metrics.spacingSm

            M3Icon {
                name: menuItem.menuIcon
                size: 20
                color: menuItem.itemColor
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
            }

            M3Text {
                text: menuItem.label
                color: menuItem.itemColor
                font.pixelSize: 14
                font.weight: Font.Medium
                Layout.fillWidth: true
            }
        }

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }

        onClicked: menuItem.activated()
    }
}
