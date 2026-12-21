pragma ComponentBehavior: Bound

import QtQuick
import qs.src.design
import "ClockConfig.js" as ClockConfig

// Port of end4's clock widget family. end4 places a fixed-size clock freely
// on the wallpaper (with separate lock-screen styles and a draggable canvas);
// here the clock fills an arbitrary home-grid cell, so each style selects its
// layout from the available width/height instead of a resize handle.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null

    clip: true

    readonly property var config: root.widgetConfig ?? ({})
    readonly property string clockStyle: ClockConfig.text(root.config, "style", "cookie")
    readonly property bool adaptiveAlignment: ClockConfig.bool(root.config, "adaptiveAlignment", true)
    readonly property string digitalOrientation: ClockConfig.text(root.config, "digitalOrientation", "auto")
    // Tall, narrow cells stack the digital clock; wide cells keep one line.
    readonly property bool digitalVertical: root.digitalOrientation === "vertical"
        || (root.digitalOrientation !== "horizontal" && root.height > root.width * 1.15)

    // end4 aligns the digital text to the screen third the clock sits in.
    // The widget's position inside the home surface plays that role here.
    readonly property int textHorizontalAlignment: {
        if (!root.adaptiveAlignment || root.digitalVertical || !root.home)
            return Text.AlignHCenter;
        const target = root.home && root.home.contentItem ? root.home.contentItem : root.parent;
        const origin = root.mapToItem(target, 0, 0);
        const surfaceWidth = Number(root.home.width ?? 0);
        if (!Number.isFinite(surfaceWidth) || surfaceWidth <= 0)
            return Text.AlignHCenter;
        if (origin.x < surfaceWidth / 3)
            return Text.AlignLeft;
        if (origin.x > surfaceWidth * 2 / 3)
            return Text.AlignRight;
        return Text.AlignHCenter;
    }

    readonly property string clockColorKey: ClockConfig.text(root.config, "color", "")
    // end4 color settings store a role suffix such as "primary" or "layer1".
    readonly property var colorRoleAliases: ({
            "layer0": "surface",
            "onLayer0": "onSurface",
            "layer1": "surfaceContainerLow",
            "onLayer1": "onSurface",
            "layer2": "surfaceContainer",
            "layer3": "surfaceContainerHigh",
            "layer4": "surfaceContainerHighest",
            "layer0Border": "outlineVariant"
        })
    readonly property color resolvedClockColor: {
        if (root.clockColorKey === "")
            return Theme.colors.onSurface;
        const propName = "col" + root.clockColorKey.charAt(0).toUpperCase() + root.clockColorKey.slice(1);
        const role = propName.slice(3);
        const roleName = role.charAt(0).toLowerCase() + role.slice(1);
        return Theme.colors[root.colorRoleAliases[roleName] ?? roleName] ?? Theme.colors.onSurface;
    }

    readonly property bool needsSecondPrecision: root.clockStyle === "cookie"
        && ClockConfig.bool(root.config, "secondPrecision", false)
    property date now: new Date()

    function nextTickInterval(): int {
        if (root.needsSecondPrecision)
            return 1000;
        const current = new Date();
        return Math.max(1000, (60 - current.getSeconds()) * 1000 - current.getMilliseconds());
    }

    Timer {
        id: clockTimer

        interval: root.nextTickInterval()
        repeat: root.needsSecondPrecision
        running: true
        onTriggered: {
            root.now = new Date();
            if (!root.needsSecondPrecision) {
                clockTimer.interval = root.nextTickInterval();
                clockTimer.restart();
            }
        }
    }

    onNeedsSecondPrecisionChanged: {
        root.now = new Date();
        clockTimer.interval = root.nextTickInterval();
        clockTimer.restart();
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.clockStyle === "digital"
            ? digitalClock
            : root.clockStyle === "daily"
                ? dailyClock
                : root.clockStyle === "pixel"
                    ? pixelClock
                    : cookieClock
    }

    Component {
        id: cookieClock

        CookieClock {
            now: root.now
            config: root.config
        }
    }

    Component {
        id: digitalClock

        DigitalClock {
            now: root.now
            config: root.config
            colText: root.resolvedClockColor
            textHorizontalAlignment: root.textHorizontalAlignment
            vertical: root.digitalVertical
        }
    }

    Component {
        id: dailyClock

        DailyClock {
            now: root.now
            config: root.config
            colText: root.resolvedClockColor
        }
    }

    Component {
        id: pixelClock

        PixelClock {
            now: root.now
            config: root.config
        }
    }
}
