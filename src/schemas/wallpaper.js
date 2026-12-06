.pragma library

.import "../services/audio/CavaConfig.js" as CavaConfig

const schema = {
    folder: {
        type: "string",
        default: "",
        label: "Wallpaper folder",
        description: "Folder scanned for wallpaper images and videos. Leave empty to use Pictures/Wallpapers.",
        group: "wallpaper",
        order: 10
    },
    selectedFile: {
        type: "string",
        default: "",
        label: "Selected wallpaper",
        description: "Explicit wallpaper path. Leave empty to use the first file in the folder.",
        group: "wallpaper",
        order: 20
    },
    visualizer: {
        type: "bool",
        default: true,
        label: "Audio visualizer",
        description: "Show reactive audio bars along the bottom of the desktop. Requires Cava.",
        group: "wallpaper",
        order: 30
    },
    visualizerOnlyWithMedia: {
        type: "bool",
        default: false,
        label: "Only while playing",
        description: "Show the visualizer only while an MPRIS media player is playing.",
        group: "wallpaper",
        order: 35
    },
    visualizerPreset: {
        type: "enum",
        default: "balanced",
        options: CavaConfig.presetOptions(),
        label: "Visualizer preset",
        description: "Cava response style: gravity, smoothing, sensitivity, and frequency range.",
        group: "wallpaper",
        order: 40
    },
    visualizerMaxHeight: {
        type: "int",
        default: 14,
        minimum: 5,
        maximum: 40,
        stepSize: 1,
        label: "Visualizer height",
        description: "Maximum bar height as a percentage of the screen height.",
        group: "wallpaper",
        order: 50
    },
    visualizerRefreshRate: {
        type: "int",
        default: 60,
        minimum: 10,
        maximum: 144,
        stepSize: 1,
        label: "Visualizer refresh rate",
        description: "Cava spectrum updates per second.",
        group: "wallpaper",
        order: 60
    },
    visualizerBarCount: {
        type: "int",
        default: 96,
        minimum: 8,
        maximum: 256,
        stepSize: 1,
        label: "Visualizer bars",
        description: "Number of spectrum bars produced by Cava.",
        group: "wallpaper",
        order: 70
    }
};
