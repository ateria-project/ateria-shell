.pragma library

const schema = {
    family: {
        type: "string",
        default: "Google Sans",
        label: "Interface font",
        description: "Font family used by the bar, panels and controls.",
        group: "typography",
        order: 10
    },
    displayFamily: {
        type: "string",
        default: "Google Sans Display",
        label: "Display font",
        description: "Font family used for large headlines, the clock and other display text.",
        group: "typography",
        order: 15
    },
    monoFamily: {
        type: "string",
        default: "Google Sans Code",
        label: "Monospace font",
        description: "Font family used for code and fixed-width text.",
        group: "typography",
        order: 20
    },
    emojiFamily: {
        type: "string",
        default: "Noto Color Emoji",
        label: "Emoji font",
        description: "Fallback font used for emoji.",
        group: "typography",
        order: 30
    }
};
