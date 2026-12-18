import QtQuick
import QtQuick.Window
import Quickshell
import qs.src.app
import qs.src.core.settings
import qs.src.design
import qs.src.services.bar
import qs.src.services.screenrecording
import qs.src.services.workspace
import "tray"
import "workspace"
import "workspace/WorkspaceLayout.js" as WorkspaceLayout
import "BarLayout.js" as BarLayout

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
    // Keep the displayed layout separate from the requested setting so the
    // position animation can be armed before the new target positions land.
    property string displayedLayout: "original"
    readonly property var layoutModel: BarLayout.resolve(window.displayedLayout)

    property var widgetWidths: ({})
    property int metricsRevision: 0
    property var _layoutCache: ({ "revision": -1, "width": -1, "model": null, "positions": ({}) })
    property bool positionAnimationsReady: false
    property bool layoutTransitionActive: false
    property bool groupedTaskbar: false
    readonly property bool useGroupedTaskbar: window.groupedTaskbar

    function setWidgetWidth(widgetId, width): void {
        const key = String(widgetId);
        const value = Math.max(0, Number(width) || 0);
        if (Number(window.widgetWidths[key] ?? 0) === value)
            return;
        window.widgetWidths[key] = value;
        window.metricsRevision += 1;
    }

    function widgetWidth(widgetId): real {
        window.metricsRevision;
        return Number(window.widgetWidths[String(widgetId)] ?? 0);
    }

    function zoneWidth(zone): real {
        const ids = window.layoutModel[zone] ?? [];
        let width = 0;
        for (let index = 0; index < ids.length; ++index) {
            width += window.widgetWidth(ids[index]);
            if (index > 0)
                width += Metrics.spacingXs;
        }
        return width;
    }

    function layoutPositions(): var {
        const revision = window.metricsRevision;
        const model = window.layoutModel;
        const width = window.width;
        const cache = window._layoutCache;
        if (cache.revision === revision && cache.width === width && cache.model === model)
            return cache.positions;

        const positions = {};
        const spacing = Metrics.spacingXs;
        const centerWidth = window.zoneWidth("center");
        const rightWidth = window.zoneWidth("right");

        for (const zone of ["left", "center", "right"]) {
            const ids = model[zone] ?? [];
            let x = zone === "left"
                ? 6
                : zone === "center"
                    ? (width - centerWidth) / 2
                    : width - 6 - rightWidth;

            for (const id of ids) {
                positions[id] = x;
                x += window.widgetWidth(id) + spacing;
            }
        }

        // Mutate the cache object in place. This function runs from position
        // bindings and must not emit a property change while computing them.
        cache.revision = revision;
        cache.width = width;
        cache.model = model;
        cache.positions = positions;
        return positions;
    }

    function widgetX(widgetId): real {
        return Number(window.layoutPositions()[String(widgetId)] ?? 0);
    }

    function isWidgetVisible(widgetId): bool {
        return BarLayout.zoneFor(window.layoutModel, widgetId).length > 0;
    }

    function updateTaskbarMode(): void {
        if (!BarSettings.combineWorkspacesAndWindows) {
            window.groupedTaskbar = false;
            return;
        }

        let availableSpace = 0;
        switch (BarSettings.layout) {
        case BarSettings.layoutOriginal:
            availableSpace = (window.width - window.widgetWidth("clockWeather")) / 2 - 24
                - window.widgetWidth("launcher") - window.widgetWidth("wallpaper")
                - Metrics.spacingXs * 2;
            break;
        case BarSettings.layoutClockLeft:
            availableSpace = window.width - window.zoneWidth("left") - window.zoneWidth("right")
                - Metrics.spacingXl * 2;
            break;
        case BarSettings.layoutTasksCenter:
            availableSpace = window.width - window.zoneWidth("right")
                - window.widgetWidth("launcher") - window.widgetWidth("wallpaper")
                - Metrics.spacingXs * 2 - 24;
            break;
        case BarSettings.layoutCompact:
            availableSpace = window.width - window.zoneWidth("right")
                - window.widgetWidth("launcher") - window.widgetWidth("wallpaper")
                - window.widgetWidth("clockWeather")
                - Metrics.spacingXs * 3 - 24;
            break;
        default:
            availableSpace = 0;
            break;
        }

        const requiredSpace = window.workspaceLayout.totalWidth + Metrics.spacingXs * 2;
        const hysteresis = 24;
        if (window.groupedTaskbar) {
            if (requiredSpace > availableSpace + hysteresis)
                window.groupedTaskbar = false;
        } else if (requiredSpace <= availableSpace - hysteresis) {
            window.groupedTaskbar = true;
        }
    }

    function updateTaskbarModeLater(): void {
        Qt.callLater(() => window.updateTaskbarMode());
    }

    onWidthChanged: window.updateTaskbarModeLater()
    onWorkspaceLayoutChanged: window.updateTaskbarModeLater()
    onLayoutModelChanged: window.updateTaskbarModeLater()
    onMetricsRevisionChanged: window.updateTaskbarModeLater()

    Connections {
        // PanelWindow is a ProxyWindowBase, not a QQuickWindow, so it has no
        // activeFocusItem of its own. The attached Window object exposes the
        // backing window's focus item.
        target: window.contentItem.Window

        // Keyboard activation still has a meaningful anchor: the focused bar
        // widget. Hover covers pointer activation, focus covers Tab/Enter.
        function onActiveFocusItemChanged(): void {
            const item = window.contentItem.Window.activeFocusItem;
            if (!item) {
                SurfaceController.clearTriggerAnchor("focus");
                return;
            }
            const point = item.mapToItem(null, item.width / 2, 0);
            SurfaceController.setTriggerAnchor(point.x, window.outputName, "focus");
        }
    }

    Connections {
        target: BarSettings

        function onCombineWorkspacesAndWindowsChanged() { window.updateTaskbarModeLater(); }

        function onLayoutChanged() {
            if (Motion.reducedMotion) {
                window.displayedLayout = BarSettings.layout;
                window.layoutTransitionActive = false;
                window.updateTaskbarModeLater();
                return;
            }

            window.layoutTransitionActive = true;
            layoutTransitionTimer.restart();
            Qt.callLater(() => {
                window.displayedLayout = BarSettings.layout;
            });
        }
    }

    Timer {
        id: layoutTransitionTimer
        interval: Motion.durationSpatialDefault + 80
        repeat: false
        onTriggered: window.layoutTransitionActive = false
    }

    property bool entranceStarted: false

    readonly property int surfaceEntranceDuration: Motion.durationLong
    readonly property int contentEntranceDuration: Motion.durationMedium
    readonly property int contentEntranceDelay: window.surfaceEntranceDuration

    function entranceOffset(): real {
        const distance = window.height > 0 ? window.height : window.implicitHeight;
        return BarSettings.barAtBottom ? distance : -distance;
    }

    function setEntranceOffsets(offset: real): void {
        barSurfaceSlide.y = offset;
        contentSlide.y = offset;
    }

    function playEntrance(): void {
        if (window.entranceStarted || !window.visible || !SettingsStore.ready)
            return;

        if (Motion.reducedMotion) {
            window.setEntranceOffsets(0);
            window.entranceStarted = true;
            window.positionAnimationsReady = true;
            return;
        }

        window.setEntranceOffsets(window.entranceOffset());
        window.entranceStarted = true;
        entranceAnimation.start();
        Qt.callLater(() => {
            window.positionAnimationsReady = true;
        });
    }

    Component.onCompleted: {
        window.displayedLayout = BarSettings.layout;
        Qt.callLater(() => window.playEntrance());
        Qt.callLater(() => window.updateTaskbarMode());
    }
    onVisibleChanged: {
        if (window.visible)
            window.playEntrance();
    }

    Connections {
        target: SettingsStore
        function onReadyChanged(): void {
            Qt.callLater(() => window.playEntrance());
        }
    }

    implicitHeight: BarSettings.height
    color: "transparent"

    anchors {
        top: !BarSettings.barAtBottom
        bottom: BarSettings.barAtBottom
        left: true
        right: true
    }

    function widgetComponent(id: string): Component {
        switch (id) {
        case "launcher": return launcherComponent;
        case "wallpaper": return wallpaperComponent;
        case "tasks": return tasksComponent;
        case "clockWeather": return clockWeatherComponent;
        case "media": return mediaComponent;
        case "tray": return trayComponent;
        case "notifications": return notificationsComponent;
        case "status": return statusComponent;
        default: return null;
        }
    }

    Item {
        id: viewport

        anchors.fill: parent
        visible: window.entranceStarted
        clip: true

        HoverHandler {
            // Keep the last widget anchor while moving between widgets; only
            // discard it when the pointer actually leaves the bar.
            onHoveredChanged: {
                if (!hovered)
                    SurfaceController.clearTriggerAnchor("hover");
            }
        }

        Item {
            id: content

            anchors.fill: parent

            Rectangle {
                id: barSurface

                anchors.fill: parent
                color: Theme.barSurface
                transform: Translate { id: barSurfaceSlide }
            }

            Item {
                id: widgetLayer

                anchors.fill: parent
                transform: Translate { id: contentSlide }

                Repeater {
                    model: BarLayout.widgetOrder

                    delegate: Loader {
                        id: widgetLoader

                        required property string modelData

                        width: implicitWidth
                        height: implicitHeight
                        x: window.widgetX(modelData)
                        y: (window.height - height) / 2
                        visible: window.isWidgetVisible(modelData)
                        sourceComponent: window.widgetComponent(modelData)
                        asynchronous: false

                        Behavior on x {
                            enabled: window.positionAnimationsReady
                                && window.layoutTransitionActive
                                && !Motion.reducedMotion

                            NumberAnimation {
                                duration: Motion.durationSpatialDefault
                                easing.type: Motion.easingExpressiveSpatial
                                easing.bezierCurve: Motion.expressiveDefaultSpatialCurve
                            }
                        }

                        HoverHandler {
                            onHoveredChanged: {
                                if (!hovered)
                                    return;
                                const point = widgetLoader.mapToItem(null, widgetLoader.width / 2, 0);
                                SurfaceController.setTriggerAnchor(point.x, window.outputName, "hover");
                            }
                        }

                        onLoaded: window.setWidgetWidth(modelData, item.width)
                        onWidthChanged: window.setWidgetWidth(modelData, width)
                        onImplicitWidthChanged: window.setWidgetWidth(modelData, implicitWidth)
                    }
                }
            }
        }
    }

    Component {
        id: launcherComponent

        LauncherButton {
            screen: window.screen
        }
    }

    Component {
        id: wallpaperComponent

        WallpaperButton {
            screen: window.screen
        }
    }

    Component {
        id: tasksComponent

        Loader {
            asynchronous: false
            sourceComponent: window.useGroupedTaskbar ? groupedTaskbarComponent : splitTaskbarComponent
        }
    }

    Component {
        id: clockWeatherComponent

        Row {
            spacing: Metrics.spacingSm

            ClockWidget {
                screen: window.screen
                showBackgroundPill: BarSettings.showClockBackground
            }

            WeatherWidget {
                screen: window.screen
            }
        }
    }

    Component {
        id: mediaComponent

        MediaWidget {}
    }

    Component {
        id: trayComponent

        SystemTrayWidget {
            expanded: BarSettings.systemTrayExpanded
            onExpandedRequested: expanded => BarSettings.setSystemTrayExpanded(expanded)
        }
    }

    Component {
        id: notificationsComponent

        NotificationIndicator {
            screen: window.screen
        }
    }

    Component {
        id: statusComponent

        StatusArea {
            screen: window.screen
            hasBattery: true
            recording: ScreenRecorderService.recording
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

        Item {
            id: splitTaskbarHost

            property real targetWidth: splitTaskbar.implicitWidth
            property bool widthAnimating: false
            implicitWidth: splitTaskbarHost.targetWidth
            implicitHeight: splitTaskbar.implicitHeight
            width: splitTaskbarHost.targetWidth
            height: splitTaskbar.implicitHeight
            clip: splitTaskbarHost.widthAnimating

            Behavior on targetWidth {
                id: widthBehavior
                enabled: !Motion.reducedMotion

                NumberAnimation {
                    duration: Motion.durationMedium
                    easing.type: Motion.easingEmphasized
                    easing.bezierCurve: Motion.emphasizedCurve
                    onRunningChanged: splitTaskbarHost.widthAnimating = running
                }
            }

            Row {
                id: splitTaskbar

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
    }

    ParallelAnimation {
        id: entranceAnimation

        BarEntranceAnimation {
            slideTarget: barSurfaceSlide
            slideDuration: window.surfaceEntranceDuration
        }

        BarEntranceAnimation {
            slideTarget: contentSlide
            delay: window.contentEntranceDelay
            slideDuration: window.contentEntranceDuration
        }
    }
}
