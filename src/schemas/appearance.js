.pragma library

// Appearance schema. Pure data: no UI, no imports.
const schema = {
    mode: {
        type: "enum",
        default: "dark",
        options: [
            { id: "light", label: "Light" },
            { id: "dark", label: "Dark" },
            { id: "system", label: "Follow system" },
            { id: "scheduled", label: "Scheduled" }
        ],
        label: "Appearance",
        description: "Light, dark, follow the desktop preference, or switch on a schedule.",
        group: "appearance",
        order: 10
    },
    lightStart: {
        type: "string",
        default: "07:00",
        label: "Light theme starts",
        description: "24-hour time when the light scheme begins.",
        group: "appearance",
        order: 20
    },
    darkStart: {
        type: "string",
        default: "19:00",
        label: "Dark theme starts",
        description: "24-hour time when the dark scheme begins.",
        group: "appearance",
        order: 30
    },
    reducedMotion: {
        type: "bool",
        default: false,
        label: "Reduce motion",
        description: "Disable spatial animations while keeping layout and state changes immediate.",
        group: "appearance",
        order: 40
    },
    widgetAccentStyle: {
        type: "enum",
        default: "categorized",
        options: [
            { id: "muted", label: "Muted" },
            { id: "categorized", label: "Categorized" },
            { id: "soft", label: "Soft" }
        ],
        label: "Widget accents",
        description: "Chooses how active bar widgets are tinted.",
        group: "appearance",
        order: 45
    },
    paletteStyle: {
        type: "enum",
        default: "tonalSpot",
        options: [
            { id: "tonalSpot", label: "Tonal spot" },
            { id: "vibrant", label: "Vibrant" },
            { id: "expressive", label: "Expressive" },
            { id: "neutral", label: "Neutral" }
        ],
        label: "Palette style",
        description: "Character of the Material palette generated from the wallpaper.",
        group: "appearance",
        order: 50
    }
};
