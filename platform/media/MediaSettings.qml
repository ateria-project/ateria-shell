pragma Singleton

import QtQuick
import qs.platform.settings

QtObject {
    id: root

    readonly property string showAll: "all"
    readonly property string showOnlyListed: "only-listed"
    readonly property string showAllExceptListed: "all-except-listed"

    readonly property string browserMusicOnly: "music-only"
    readonly property string browserAllMedia: "all"
    readonly property string browserNoMedia: "none"

    readonly property var defaultPreferredMusicApplications: [
        "spotify",
        "ncspot",
        "cider",
        "apple-music",
        "apple music",
        "youtube-music",
        "youtube music",
        "tidal",
        "deezer",
        "rhythmbox",
        "lollypop",
        "amberol",
        "elisa",
        "audacious",
        "strawberry",
        "cantata",
        "quodlibet",
        "quod libet",
        "tauon",
        "gnome-music",
        "gnome.music",
        "g4music",
        "nuclear",
        "feishin",
        "cmus",
        "pithos",
        "shortwave",
        "gpodder",
        "kasts",
        "pocket-casts",
        "pocket casts",
        "music player daemon"
    ]

    readonly property var defaultBrowserApplications: [
        "chromium",
        "chrome",
        "firefox",
        "brave",
        "vivaldi",
        "helium",
        "opera",
        "microsoft-edge",
        "zen-browser",
        "floorp"
    ]

    // Browser media sessions do not report which site is playing, so these
    // host hints are used when a browser exposes the page URL. Chromium and
    // its forks (including Helium) do not expose it, so music sessions are
    // also detected from their album metadata.
    readonly property var defaultBrowserMusicSites: [
        "music.youtube.com",
        "open.spotify.com",
        "soundcloud.com",
        "bandcamp.com",
        "tidal.com",
        "deezer.com",
        "music.apple.com",
        "pandora.com",
        "iheart.com",
        "mixcloud.com",
        "audiomack.com",
        "radio.garden",
        "somafm.com",
        "di.fm"
    ]

    readonly property var schema: ({
            "applicationFilterMode": {
                type: "enum",
                defaultValue: root.showAll,
                options: [
                    { id: root.showAll, label: qsTr("All apps") },
                    { id: root.showOnlyListed, label: qsTr("Only listed apps") },
                    { id: root.showAllExceptListed, label: qsTr("All except listed apps") }
                ],
                label: qsTr("App filter"),
                description: qsTr("Choose which apps the media widget can use."),
                group: "source filters",
                order: 10
            },
            "applications": {
                type: "list",
                items: { type: "string" },
                defaultValue: [],
                label: qsTr("Apps"),
                description: qsTr("App names or desktop entry IDs used by the app filter above."),
                group: "source filters",
                order: 20
            },

            "browserMediaFilter": {
                type: "enum",
                defaultValue: root.browserMusicOnly,
                options: [
                    { id: root.browserMusicOnly, label: qsTr("Music only") },
                    { id: root.browserAllMedia, label: qsTr("All browser media") },
                    { id: root.browserNoMedia, label: qsTr("No browser media") }
                ],
                label: qsTr("Browser media"),
                description: qsTr("Choose what media from browsers may appear. Music only hides regular videos and social posts while keeping music sites like YouTube Music and Spotify."),
                group: "source filters",
                order: 30
            },

            "browserMusicSites": {
                type: "list",
                items: { type: "string" },
                defaultValue: root.defaultBrowserMusicSites,
                label: qsTr("Music sites"),
                description: qsTr("URL fragments treated as music when a browser reports the page URL. Chromium browsers do not report it, so their album metadata is used instead."),
                group: "source filters",
                order: 40
            },

            "preferredMusicApplications": {
                type: "list",
                items: { type: "string" },
                defaultValue: root.defaultPreferredMusicApplications,
                label: qsTr("Preferred music apps"),
                description: qsTr("When several apps have media, prioritize app names or desktop entry IDs in this list."),
                group: "player priority",
                order: 50
            },

            "browserApplications": {
                type: "list",
                items: { type: "string" },
                defaultValue: root.defaultBrowserApplications,
                label: qsTr("Browser apps"),
                description: qsTr("Treat matches from this list as browsers, so dedicated music apps are preferred when both are available."),
                group: "player priority",
                order: 70
            },
            "hideWhenInactive": {
                type: "bool",
                defaultValue: true,
                label: qsTr("Hide when inactive"),
                description: qsTr("Automatically hide the media widget after being paused for a specified duration."),
                group: "visibility",
                order: 80
            },
            "inactiveTimeout": {
                type: "int",
                minimum: 1,
                defaultValue: 300,
                label: qsTr("Inactivity timeout (seconds)"),
                description: qsTr("How many seconds to wait after playback is paused before hiding the media widget."),
                group: "visibility",
                order: 90
            }
        })

    readonly property string applicationFilterMode: SettingsService.value("media", "applicationFilterMode") || root.showAll
    readonly property var applications: SettingsService.value("media", "applications") || []
    readonly property var preferredMusicApplications: SettingsService.value("media", "preferredMusicApplications") || root.defaultPreferredMusicApplications
    readonly property var browserApplications: SettingsService.value("media", "browserApplications") || root.defaultBrowserApplications
    readonly property string browserMediaFilter: SettingsService.value("media", "browserMediaFilter") || root.browserMusicOnly
    readonly property var browserMusicSites: SettingsService.value("media", "browserMusicSites") || root.defaultBrowserMusicSites
    readonly property bool hideWhenInactive: SettingsService.value("media", "hideWhenInactive") ?? false
    readonly property int inactiveTimeout: SettingsService.value("media", "inactiveTimeout") ?? 10

    function setApplicationFilterMode(value): bool {
        return SettingsService.setValue("media", "applicationFilterMode", value);
    }

    function setApplications(value): bool {
        return SettingsService.setValue("media", "applications", value);
    }

    function setPreferredMusicApplications(value): bool {
        return SettingsService.setValue("media", "preferredMusicApplications", value);
    }

    function setBrowserApplications(value): bool {
        return SettingsService.setValue("media", "browserApplications", value);
    }

    function setBrowserMediaFilter(value): bool {
        return SettingsService.setValue("media", "browserMediaFilter", value);
    }

    function setBrowserMusicSites(value): bool {
        return SettingsService.setValue("media", "browserMusicSites", value);
    }

    function setHideWhenInactive(value): bool {
        return SettingsService.setValue("media", "hideWhenInactive", value);
    }

    function setInactiveTimeout(value): bool {
        return SettingsService.setValue("media", "inactiveTimeout", value);
    }
}
