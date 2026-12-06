.pragma library

const schema = {
    captureEnabled: {
        type: "bool",
        default: true,
        label: "Capture clipboard",
        description: "Store text and images copied to the Wayland clipboard.",
        group: "clipboard",
        order: 10
    }
};
