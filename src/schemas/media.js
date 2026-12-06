.pragma library

const preferredMusicApplications = [
    "spotify", "ncspot", "cider", "apple-music", "apple music",
    "youtube-music", "youtube music", "tidal", "deezer", "rhythmbox",
    "lollypop", "amberol", "elisa", "audacious", "strawberry", "cantata",
    "quodlibet", "quod libet", "tauon", "gnome-music", "gnome.music",
    "g4music", "nuclear", "feishin", "cmus", "pithos", "shortwave",
    "gpodder", "kasts", "pocket-casts", "pocket casts", "music player daemon"
];

const browserApplications = [
    "chromium", "chrome", "firefox", "brave", "vivaldi", "helium",
    "opera", "microsoft-edge", "zen-browser", "floorp"
];

const browserMusicSites = [
    "music.youtube.com", "open.spotify.com", "soundcloud.com",
    "bandcamp.com", "tidal.com", "deezer.com", "music.apple.com",
    "pandora.com", "iheart.com", "mixcloud.com", "audiomack.com",
    "radio.garden", "somafm.com", "di.fm"
];

const schema = {
    applicationFilterMode: {
        type: "enum",
        default: "all",
        options: [
            { id: "all", label: "All apps" },
            { id: "only-listed", label: "Only listed apps" },
            { id: "all-except-listed", label: "All except listed apps" }
        ],
        label: "App filter",
        description: "Choose which apps the media widget can use.",
        group: "source filters",
        order: 10
    },
    applications: {
        type: "list",
        items: { type: "string" },
        default: [],
        label: "Apps",
        description: "App names or desktop entry IDs used by the app filter above.",
        group: "source filters",
        order: 20
    },
    browserMediaFilter: {
        type: "enum",
        default: "music-only",
        options: [
            { id: "music-only", label: "Music only" },
            { id: "all", label: "All browser media" },
            { id: "none", label: "No browser media" }
        ],
        label: "Browser media",
        description: "Choose what media from browsers may appear.",
        group: "source filters",
        order: 30
    },
    browserMusicSites: {
        type: "list",
        items: { type: "string" },
        default: browserMusicSites,
        label: "Music sites",
        description: "URL fragments treated as music when a browser reports the page URL.",
        group: "source filters",
        order: 40
    },
    preferredMusicApplications: {
        type: "list",
        items: { type: "string" },
        default: preferredMusicApplications,
        label: "Preferred music apps",
        description: "When several apps have media, prioritize these app names or desktop entry IDs.",
        group: "player priority",
        order: 50
    },
    browserApplications: {
        type: "list",
        items: { type: "string" },
        default: browserApplications,
        label: "Browser apps",
        description: "Treat matches from this list as browsers so dedicated music apps are preferred.",
        group: "player priority",
        order: 70
    },
    hideWhenInactive: {
        type: "bool",
        default: true,
        label: "Hide when inactive",
        description: "Automatically hide the media widget after being paused for a specified duration.",
        group: "visibility",
        order: 80
    },
    inactiveTimeout: {
        type: "int",
        minimum: 1,
        default: 300,
        label: "Inactivity timeout (seconds)",
        description: "How many seconds to wait after playback is paused before hiding the media widget.",
        group: "visibility",
        order: 90
    }
};
