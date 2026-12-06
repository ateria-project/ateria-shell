pragma Singleton

import QtQuick
import qs.src.core.settings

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

    readonly property string applicationFilterMode: SettingsStore.value("media", "applicationFilterMode") || root.showAll
    readonly property var applications: SettingsStore.value("media", "applications") || []
    readonly property var preferredMusicApplications: SettingsStore.value("media", "preferredMusicApplications") || root.defaultPreferredMusicApplications
    readonly property var browserApplications: SettingsStore.value("media", "browserApplications") || root.defaultBrowserApplications
    readonly property string browserMediaFilter: SettingsStore.value("media", "browserMediaFilter") || root.browserMusicOnly
    readonly property var browserMusicSites: SettingsStore.value("media", "browserMusicSites") || root.defaultBrowserMusicSites
    readonly property bool hideWhenInactive: SettingsStore.value("media", "hideWhenInactive") ?? true
    readonly property int inactiveTimeout: SettingsStore.value("media", "inactiveTimeout") ?? 300

    function setApplicationFilterMode(value): bool {
        return SettingsStore.setValue("media", "applicationFilterMode", value);
    }

    function setApplications(value): bool {
        return SettingsStore.setValue("media", "applications", value);
    }

    function setPreferredMusicApplications(value): bool {
        return SettingsStore.setValue("media", "preferredMusicApplications", value);
    }

    function setBrowserApplications(value): bool {
        return SettingsStore.setValue("media", "browserApplications", value);
    }

    function setBrowserMediaFilter(value): bool {
        return SettingsStore.setValue("media", "browserMediaFilter", value);
    }

    function setBrowserMusicSites(value): bool {
        return SettingsStore.setValue("media", "browserMusicSites", value);
    }

    function setHideWhenInactive(value): bool {
        return SettingsStore.setValue("media", "hideWhenInactive", value);
    }

    function setInactiveTimeout(value): bool {
        return SettingsStore.setValue("media", "inactiveTimeout", value);
    }
}
