.pragma library

const schema = {
    frameRate: {
        type: "enum",
        default: "60",
        options: [
            { id: "30", label: "30 fps" },
            { id: "60", label: "60 fps" }
        ],
        label: "Frame rate",
        description: "Recording frame rate.",
        group: "recording",
        order: 10
    },
    recordAudio: {
        type: "bool",
        default: true,
        label: "Record audio",
        description: "Include the default output audio in the recording.",
        group: "recording",
        order: 20
    },
    notifyOnStart: {
        type: "bool",
        default: true,
        label: "Notify when recording starts",
        description: "Other recording alerts stay enabled.",
        group: "notifications",
        order: 25
    },
    outputDirectory: {
        type: "string",
        default: "",
        label: "Output directory",
        description: "Leave empty to use Movies/Screen Recordings.",
        group: "recording",
        order: 30
    }
};
