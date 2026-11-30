import QtQuick
import Quickshell
import qs.features.notifications.components
import qs.platform.screenrecording
import qs.platform.settings
import qs.platform.workspace
import qs.theme
import "tray"
import "workspace"
import "workspace/WorkspaceLayout.js" as WorkspaceLayout

PanelWindow {
    id: window

    readonly property string outputName: window.screen ? window.screen.name : ""
    readonly property int workspacePageSize: 9
    readonly property var workspaceView: WorkspaceService.viewForOutput(
        window.outputName,
        window.workspacePageSize
    )
    readonly property var workspaceLayout: WorkspaceLayout.build(
        window.workspaceView,
        BarSettings.showWorkspaceNumbers,
        Metrics.spacingXs,
        Metrics.spacingSm
    )

    readonly property bool useGroupedTaskbar: {
        if (!BarSettings.combineWorkspacesAndWindows)
            return false;

        const availableSpace = (window.width - clockWidget.width) / 2 - 24;
        const requiredSpace = launcher.width + leftContainer.spacing + window.workspaceLayout.totalWidth;
        return requiredSpace <= availableSpace;
    }

    property bool entranceStarted: false

    // The bar surface enters first. Widgets follow in a left-to-right stagger
    // once the surface has settled.
    readonly property int surfaceEntranceDuration: Motion.durationLong
    readonly property int widgetEntranceDuration: Motion.durationMedium
    readonly property int widgetStaggerDelay: Motion.scaledDuration(32)
    readonly property int widgetEntranceStartDelay: window.surfaceEntranceDuration

    function widgetEntranceDelay(index: int): int {
        return window.widgetEntranceStartDelay + window.widgetStaggerDelay * index;
    }

    function entranceOffset(): real {
        const distance = window.height > 0 ? window.height : window.implicitHeight;
        return BarSettings.barAtBottom ? distance : -distance;
    }

    function setEntranceOffsets(offset: real): void {
        barSurfaceSlide.y = offset;
        launcherSlide.y = offset;
        wallpaperSlide.y = offset;
        taskbarSlide.y = offset;
        clockSlide.y = offset;
        weatherSlide.y = offset;
        traySlide.y = offset;
        mediaSlide.y = offset;
        notificationSlide.y = offset;
        statusSlide.y = offset;
    }

    function playEntrance(): void {
        if (window.entranceStarted || !window.visible || !SettingsService.ready)
            return;

        if (Motion.reducedMotion) {
            window.setEntranceOffsets(0);
            window.entranceStarted = true;
            return;
        }

        window.setEntranceOffsets(window.entranceOffset());
        window.entranceStarted = true;
        entranceAnimation.start();

        if (weatherWidget.visible) {
            weatherRevealAnimation.delay = window.widgetEntranceDelay(4);
            weatherRevealAnimation.start();
        }
    }

    function playWeatherEntrance(): void {
        if (!window.visible || !window.entranceStarted || !weatherWidget.visible || Motion.reducedMotion)
            return;

        weatherSlide.y = window.entranceOffset();
        weatherRevealAnimation.delay = 0;
        weatherRevealAnimation.restart();
    }

    Component.onCompleted: Qt.callLater(() => window.playEntrance())
    onVisibleChanged: {
        if (window.visible)
            window.playEntrance();
    }

    Connections {
        target: SettingsService

        function onReadyChanged(): void {
            Qt.callLater(() => window.playEntrance());
        }
    }

    Connections {
        target: weatherWidget

        function onVisibleChanged(): void {
            if (weatherWidget.visible)
                Qt.callLater(() => window.playWeatherEntrance());
        }
    }

    implicitHeight: 38
    color: "transparent"

    anchors {
        top: !BarSettings.barAtBottom
        bottom: BarSettings.barAtBottom
        left: true
        right: true
    }

    Item {
        id: viewport

        anchors.fill: parent
        visible: window.entranceStarted
        clip: true

        Item {
            id: content

            anchors.fill: parent

            Rectangle {
                id: barSurface

                anchors.fill: parent
                color: Theme.scheme.surface
                transform: Translate {
                    id: barSurfaceSlide
                }
            }

            Row {
                id: leftContainer
                spacing: Metrics.spacingXs

                anchors {
                    left: parent.left
                    leftMargin: 6
                    verticalCenter: parent.verticalCenter
                }

                LauncherButton {
                    id: launcher
                    screen: window.screen
                    transform: Translate {
                        id: launcherSlide
                    }
                }

                WallpaperSwitcherButton {
                    id: wallpaperSwitcherBtn
                    screen: window.screen
                    transform: Translate {
                        id: wallpaperSlide
                    }
                }

                Loader {
                    id: taskArea

                    anchors.verticalCenter: parent.verticalCenter
                    asynchronous: false
                    sourceComponent: window.useGroupedTaskbar ? groupedTaskbarComponent : splitTaskbarComponent
                    transform: Translate {
                        id: taskbarSlide
                    }
                }
            }

            Component {
                id: groupedTaskbarComponent

                TaskbarWidget {
                    view: window.workspaceView
                    layoutData: window.workspaceLayout
                    useAppIcons: BarSettings.useAppIcons
                    showWorkspaceNumbers: BarSettings.showWorkspaceNumbers
                    onWorkspaceRequested: workspaceIndex => WorkspaceService.focusWorkspace(workspaceIndex, window.outputName)
                    onWindowRequested: windowId => WorkspaceService.focusWindow(windowId)
                }
            }

            Component {
                id: splitTaskbarComponent

                Row {
                    spacing: Metrics.spacingXs

                    WorkspacesWidget {
                        view: window.workspaceView
                        showWorkspaceNumbersOnHover: BarSettings.showWorkspaceNumbersOnHover
                        alwaysShowWorkspaceNumbers: BarSettings.alwaysShowWorkspaceNumbers
                        onWorkspaceRequested: workspaceIndex => WorkspaceService.focusWorkspace(workspaceIndex, window.outputName)
                    }

                    WindowsWidget {
                        view: window.workspaceView
                        useAppIcons: BarSettings.useAppIcons
                        onWindowRequested: windowId => WorkspaceService.focusWindow(windowId)
                    }
                }
            }

            ClockWidget {
                id: clockWidget
                anchors.centerIn: parent
                screen: window.screen
                showBackgroundPill: BarSettings.showClockBackground
                transform: Translate {
                    id: clockSlide
                }
            }

            WeatherWidget {
                id: weatherWidget
                anchors.left: clockWidget.right
                anchors.leftMargin: Metrics.spacingSm
                anchors.verticalCenter: parent.verticalCenter
                screen: window.screen
                transform: Translate {
                    id: weatherSlide
                }
            }

            Row {
                spacing: Metrics.spacingXs

                anchors {
                    right: parent.right
                    rightMargin: 6
                    verticalCenter: parent.verticalCenter
                }

                SystemTrayWidget {
                    id: systemTray

                    anchors.verticalCenter: parent.verticalCenter
                    expanded: BarSettings.systemTrayExpanded
                    onExpandedRequested: expanded => BarSettings.setSystemTrayExpanded(expanded)
                    transform: Translate {
                        id: traySlide
                    }
                }

                MediaWidget {
                    id: mediaWidget

                    anchors.verticalCenter: parent.verticalCenter
                    transform: Translate {
                        id: mediaSlide
                    }
                }

                NotificationIndicator {
                    id: notificationIndicator

                    anchors.verticalCenter: parent.verticalCenter
                    screen: window.screen
                    transform: Translate {
                        id: notificationSlide
                    }
                }

                StatusArea {
                    id: statusArea

                    anchors.verticalCenter: parent.verticalCenter
                    screen: window.screen
                    hasBattery: true
                    recording: ScreenRecorderService.recording
                    transform: Translate {
                        id: statusSlide
                    }
                }
            }
        }
    }

    ParallelAnimation {
        id: entranceAnimation

        // The surface and widgets start from the same edge. Widget delays keep
        // them behind the surface entrance and stagger them left to right.
        BarEntranceAnimation {
            slideTarget: barSurfaceSlide
            slideDuration: window.surfaceEntranceDuration
        }

        BarEntranceAnimation {
            slideTarget: launcherSlide
            delay: window.widgetEntranceDelay(0)
            slideDuration: window.widgetEntranceDuration
        }

        BarEntranceAnimation {
            slideTarget: wallpaperSlide
            delay: window.widgetEntranceDelay(1)
            slideDuration: window.widgetEntranceDuration
        }

        BarEntranceAnimation {
            slideTarget: taskbarSlide
            delay: window.widgetEntranceDelay(2)
            slideDuration: window.widgetEntranceDuration
        }

        BarEntranceAnimation {
            slideTarget: clockSlide
            delay: window.widgetEntranceDelay(3)
            slideDuration: window.widgetEntranceDuration
        }

        BarEntranceAnimation {
            slideTarget: traySlide
            delay: window.widgetEntranceDelay(5)
            slideDuration: window.widgetEntranceDuration
        }

        BarEntranceAnimation {
            slideTarget: mediaSlide
            delay: window.widgetEntranceDelay(6)
            slideDuration: window.widgetEntranceDuration
        }

        BarEntranceAnimation {
            slideTarget: notificationSlide
            delay: window.widgetEntranceDelay(7)
            slideDuration: window.widgetEntranceDuration
        }

        BarEntranceAnimation {
            slideTarget: statusSlide
            delay: window.widgetEntranceDelay(8)
            slideDuration: window.widgetEntranceDuration
        }
    }

    // Weather is handled separately because its visibility depends on forecast
    // data. If it was visible at startup it joins the stagger; if data arrives
    // later it slides in as soon as the widget becomes available.
    BarEntranceAnimation {
        id: weatherRevealAnimation

        slideTarget: weatherSlide
        slideDuration: window.widgetEntranceDuration
    }
}
