.pragma library

// Home screen widget schema. Widget instances are edited on the desktop, so
// the list itself is hidden from the generated settings panel; the panel only
// exposes the grid tuning.
const schema = {
    enabled: {
        type: "bool",
        default: true,
        label: "Desktop widgets",
        description: "Show widgets on the desktop. Turning this off removes the home surface entirely.",
        group: "widgets",
        order: 10
    },
    gridColumns: {
        type: "int",
        default: 24,
        minimum: 6,
        maximum: 48,
        stepSize: 1,
        label: "Grid columns",
        description: "Horizontal cells used to place and size widgets.",
        group: "widgets",
        order: 20
    },
    gridDensity: {
        type: "int",
        default: 1,
        hidden: true,
        group: "widgets",
        order: 25
    },
    cardStyle: {
        type: "enum",
        default: "solid",
        options: [
            { id: "solid", label: "Solid" },
            { id: "translucent", label: "Translucent" }
        ],
        label: "Widget background",
        description: "Solid container color (end4's default) or a translucent tint over the wallpaper.",
        group: "widgets",
        order: 27
    },
    cardOpacity: {
        type: "real",
        default: 0.55,
        minimum: 0.1,
        maximum: 1,
        stepSize: 0.05,
        label: "Widget background opacity",
        description: "Tint strength when the widget background is translucent.",
        group: "widgets",
        order: 28
    },
    widgets: {
        type: "list",
        items: {
            type: "object",
            properties: {
                id: { type: "string", default: "" },
                type: { type: "string", default: "" },
                screen: { type: "string", default: "" },
                x: { type: "int", default: 0 },
                y: { type: "int", default: 0 },
                w: { type: "int", default: 3 },
                h: { type: "int", default: 2 },
                config: { type: "map", values: { type: "string" } }
            }
        },
        default: [],
        hidden: true,
        group: "widgets",
        order: 30
    }
};
