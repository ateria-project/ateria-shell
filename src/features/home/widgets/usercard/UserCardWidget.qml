pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.src.app
import qs.src.design
import qs.src.design.components
import qs.src.services.power
import qs.src.services.wallpaper
import qs.src.services.weather
import "../../components"

// Port of end4's user card: avatar, greeting, weather quip, uptime, lock and
// session shortcuts. end4 resizes between four fixed cards with a handle; the
// grid cell now picks the closest layout. This shell has no avatar service, so
// the avatar shows the user's initial instead of the ~/.face picture.
Item {
    id: root

    property string widgetId: ""
    property var widgetConfig: ({})
    property var home: null

    readonly property int avatarSize: 64
    readonly property int blurMargin: 18
    // Theme roles can be plain color strings in a var map; converting once
    // keeps Qt.rgba(...) usable for translucent variants.
    readonly property color surfaceColor: Theme.colors.surface

    // end4 reads SystemInfo.username/hostname. There is no SystemInfo here:
    // the user name comes from the environment, the host name from the file.
    readonly property string userName: String(Quickshell.env("USER") ?? "").trim()
    readonly property string username: root.userName.length > 0 ? root.userName : "User"
    property string hostname: "localhost"
    readonly property string userDisplay: root.username.length > 10
        ? root.username
        : (root.username + "@" + root.hostname)

    // end4 uses DateTime.hour24 and DateTime.clock.date; a plain JS Date keeps
    // the same strings without a service.
    property date now: new Date()
    readonly property string greetingText: root.greetingFor(root.now.getHours())
    readonly property string todayString: "Today • "
        + root.now.toLocaleDateString(Qt.locale(), "dddd d MMM")

    // end4 reads Weather.data.description. WeatherService exposes the same
    // description through conditionText.
    readonly property string weatherDescription: WeatherService.hasData
        ? String(WeatherService.conditionText ?? "").toLowerCase()
        : ""
    readonly property var currentQuip: root.weatherQuip()

    // Uptime, also split into days / hours / minutes for the wide stats row.
    property int uptimeSeconds: 0
    readonly property int uptimeDays: Math.floor(root.uptimeSeconds / 86400)
    readonly property int uptimeHours: Math.floor((root.uptimeSeconds % 86400) / 3600)
    readonly property int uptimeMinutes: Math.floor((root.uptimeSeconds % 3600) / 60)
    readonly property string uptimeText: {
        let formatted = "";
        if (root.uptimeDays > 0)
            formatted += root.uptimeDays + "d";
        if (root.uptimeHours > 0)
            formatted += (formatted ? ", " : "") + root.uptimeHours + "h";
        if (root.uptimeMinutes > 0 || !formatted)
            formatted += (formatted ? ", " : "") + root.uptimeMinutes + "m";
        return formatted;
    }

    // Hero image of the widest layout: end4 uses the sidebar banner or the
    // wallpaper; this shell only has the wallpaper.
    readonly property string wallpaperSource: String(WallpaperService.source ?? "")
    readonly property bool wallpaperIsVideo: WallpaperService.isVideoSource(root.wallpaperSource)
    readonly property url heroSource: {
        if (!root.wallpaperIsVideo)
            return WallpaperService.playbackSource();
        const entry = WallpaperService.entryFor(root.wallpaperSource);
        return entry !== null && entry.thumbnailStatus === "ready"
            ? String(entry.thumbnailSource ?? "")
            : "";
    }

    // end4's four size modes (132x120, 276x120, 276x252, 420x252) become
    // thresholds on the cell, like the Calendar port: smallest card, wide and
    // short, the hero card, and the standard card in between.
    readonly property bool compact: root.width < 200 || root.height < 70
    readonly property bool large: root.width >= 400 && root.height >= 240
    readonly property bool wideShort: !root.compact && !root.large && root.height < 230

    function greetingFor(hour): string {
        if (hour < 12)
            return "Good Morning";
        if (hour < 18)
            return "Good Afternoon";
        return "Good Evening";
    }

    function weatherQuip(): var {
        const description = root.weatherDescription;
        if (description.includes("rain"))
            return { text: "• raining, grab a coffee", icon: "coffee" };
        if (description.includes("clear"))
            return { text: "• good day to touch grass", icon: "eco" };
        if (description.includes("cloud"))
            return { text: "• a bit cloudy today", icon: "cloud" };
        if (description.includes("snow"))
            return { text: "• snowing", icon: "ac_unit" };
        return { text: "• " + description, icon: "thermostat" };
    }

    // end4 toggles GlobalStates.settingsOpen / sessionOpen. Settings maps to
    // the settings surface; the session menu lives in quick settings.
    function openSurface(id): void {
        SurfaceController.open(id, root.home && root.home.screen ? root.home.screen : null);
    }

    FileView {
        id: hostnameFile

        path: "/etc/hostname"
        watchChanges: false
        printErrors: false
        onLoaded: {
            const name = hostnameFile.text().trim();
            if (name.length > 0)
                root.hostname = name;
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Process {
        id: uptimeProcess

        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seconds = parseFloat(text.trim().split(" ")[0]);
                if (!isNaN(seconds))
                    root.uptimeSeconds = Math.floor(seconds);
            }
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: uptimeProcess.running = true
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.compact
            ? oneByOneContent
            : root.large
                ? twoByThreeContent
                : root.wideShort ? oneByTwoContent : twoByTwoContent
    }

    // 1x1: the avatar is the whole card.
    Component {
        id: oneByOneContent

        UserAvatar {
            anchors.fill: parent
            radius: 30
            color: Theme.colors.primaryContainer
            userName: root.username
        }
    }

    // 1x2: greeting row next to a large avatar.
    Component {
        id: oneByTwoContent

        WidgetCard {
            anchors.fill: parent

            RowLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 12

                UserAvatar {
                    Layout.preferredWidth: parent.height
                    Layout.preferredHeight: parent.height
                    radius: 24
                    color: Theme.colors.surface
                    userName: root.username
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 2

                    Item { Layout.fillHeight: true }

                    M3Text {
                        Layout.fillWidth: true
                        text: "Hi, " + root.username + "!"
                        font.pixelSize: 16
                        font.weight: Font.Bold
                        color: Theme.colors.onPrimaryContainer
                    }

                    M3Text {
                        Layout.fillWidth: true
                        text: root.greetingText
                        font.pixelSize: 15
                        color: Theme.colors.onPrimaryContainer
                        opacity: 0.8
                    }

                    M3Text {
                        Layout.fillWidth: true
                        text: root.todayString
                        font.pixelSize: 12
                        color: Theme.colors.onPrimaryContainer
                        opacity: 0.6
                    }
                }
            }
        }
    }

    // 2x2: the original design. Avatar, weather quip and quick actions.
    Component {
        id: twoByTwoContent

        Item {
            id: outerRect

            anchors.fill: parent

            WidgetCard {
                anchors.fill: parent
            }

            Rectangle {
                anchors.fill: parent
                radius: 30
                color: Theme.colors.scrim
                opacity: 0.1
            }

            Rectangle {
                id: contentBox

                x: root.blurMargin
                y: root.avatarSize / 2 + root.blurMargin + 30
                width: Math.max(0, Math.min(240, outerRect.width - root.blurMargin * 2))
                color: Theme.colors.primaryContainer
                radius: 23
                implicitHeight: contentColumn.implicitHeight + 30

                ColumnLayout {
                    id: contentColumn

                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 16
                    }
                    spacing: 10

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.avatarSize / 2
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        M3Icon {
                            Layout.alignment: Qt.AlignTop
                            Layout.topMargin: 2
                            size: 16
                            name: root.currentQuip.icon
                            color: Theme.colors.onPrimaryContainer
                            opacity: 0.85
                        }

                        M3Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            font.pixelSize: 15
                            color: Theme.colors.onPrimaryContainer
                            opacity: 0.85
                            text: root.currentQuip.text
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 8

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 40
                            radius: 9999
                            color: Theme.colors.onPrimaryContainer

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 4

                                M3Icon {
                                    size: 16
                                    name: "lock"
                                    color: Theme.colors.primaryContainer
                                }

                                M3Text {
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                    color: Theme.colors.primaryContainer
                                    text: "Lock"
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: PowerService.lock()
                            }
                        }

                        Rectangle {
                            implicitWidth: 40
                            implicitHeight: 40
                            radius: 20
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.colors.onPrimaryContainer

                            M3Icon {
                                anchors.centerIn: parent
                                size: 16
                                name: "settings"
                                color: Theme.colors.onPrimaryContainer
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openSurface("settings")
                            }
                        }

                        Rectangle {
                            implicitWidth: 40
                            implicitHeight: 40
                            radius: 20
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.colors.onPrimaryContainer

                            M3Icon {
                                anchors.centerIn: parent
                                size: 16
                                name: "power_settings_new"
                                color: Theme.colors.onPrimaryContainer
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openSurface("quicksettings")
                            }
                        }
                    }
                }
            }

            UserAvatar {
                id: avatarRect

                x: root.blurMargin + 16
                y: contentBox.y - root.avatarSize / 2
                width: root.avatarSize + 10
                height: root.avatarSize + 10
                border.width: 3
                border.color: Theme.colors.surfaceContainerLow
                userName: root.username
                z: 2
            }

            ColumnLayout {
                x: avatarRect.x + avatarRect.width + 13
                y: avatarRect.y + (avatarRect.height - implicitHeight) / 2 + 20
                width: Math.max(0, outerRect.width - x - root.blurMargin)
                spacing: 0
                z: 2

                M3Text {
                    Layout.fillWidth: true
                    text: root.userDisplay
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    color: Theme.colors.onSurface
                }

                M3Text {
                    Layout.fillWidth: true
                    text: "Up • " + root.uptimeText
                    font.pixelSize: 12
                    color: Theme.colors.onSurface
                    opacity: 0.6
                }
            }
        }
    }

    // 2x3: hero banner, avatar and the uptime / action row.
    Component {
        id: twoByThreeContent

        WidgetCard {
            id: heroCard

            anchors.fill: parent

            Item {
                id: heroWrap

                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                }
                height: heroCard.height * 0.62

                Image {
                    anchors.fill: parent
                    source: root.heroSource
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    sourceSize: Qt.size(heroCard.width, heroWrap.height)
                }

                // Fade the banner into the card with a gradient quad. The card
                // already clips the rounded corners, so the old offscreen
                // OpacityMask layer (and the Qt5 effects module it needed)
                // bought nothing here.
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.55; color: "transparent" }
                        GradientStop {
                            position: 1.0
                            color: Qt.rgba(heroCard.resolvedTint.r, heroCard.resolvedTint.g,
                                heroCard.resolvedTint.b, heroCard.resolvedOpacity)
                        }
                    }
                }
            }

            // Settings shortcut, top right.
            Rectangle {
                anchors {
                    top: parent.top
                    right: parent.right
                    margins: 12
                }
                width: 34
                height: 34
                radius: width / 2
                color: Qt.rgba(root.surfaceColor.r, root.surfaceColor.g,
                    root.surfaceColor.b, 0.85)
                z: 3

                M3Icon {
                    anchors.centerIn: parent
                    name: "settings"
                    size: 18
                    color: Theme.colors.onSurface
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openSurface("settings")
                }
            }

            UserAvatar {
                id: heroAvatar

                x: 16
                y: heroWrap.height - 70
                width: root.avatarSize + 10
                height: root.avatarSize + 10
                border.width: 3
                border.color: Theme.colors.surfaceContainerLow
                userName: root.username
                z: 2
            }

            ColumnLayout {
                anchors {
                    left: parent.left
                    right: parent.right
                    top: heroAvatar.bottom
                    bottom: parent.bottom
                    leftMargin: 16
                    rightMargin: 16
                    topMargin: 6
                    bottomMargin: 12
                }
                spacing: 3

                M3Text {
                    Layout.fillWidth: true
                    Layout.topMargin: -6
                    Layout.leftMargin: 4
                    text: root.userDisplay
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    color: Theme.colors.onPrimaryContainer
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    UserCardStat {
                        value: String(root.uptimeDays)
                        label: "days"
                    }

                    Rectangle {
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 28
                        color: Theme.colors.onPrimaryContainer
                        opacity: 0.15
                    }

                    UserCardStat {
                        value: String(root.uptimeHours)
                        label: "hours"
                    }

                    Rectangle {
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 28
                        color: Theme.colors.onPrimaryContainer
                        opacity: 0.15
                    }

                    UserCardStat {
                        value: String(root.uptimeMinutes)
                        label: "min"
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 36
                        radius: 9999
                        color: Theme.colors.onPrimaryContainer

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 4

                            M3Icon {
                                size: 16
                                name: "lock"
                                color: Theme.colors.primaryContainer
                            }

                            M3Text {
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                                color: Theme.colors.primaryContainer
                                text: "Lock"
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PowerService.lock()
                        }
                    }

                    Rectangle {
                        implicitWidth: 36
                        implicitHeight: 36
                        radius: 18
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.colors.onPrimaryContainer

                        M3Icon {
                            anchors.centerIn: parent
                            size: 16
                            name: "power_settings_new"
                            color: Theme.colors.onPrimaryContainer
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openSurface("quicksettings")
                        }
                    }
                }
            }
        }
    }
}
