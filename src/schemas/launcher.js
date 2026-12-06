.pragma library

const schema = {
    usageHistory: {
        type: "map",
        values: {
            type: "object",
            properties: {
                count: { type: "int", minimum: 1, default: 1 },
                lastLaunched: { type: "real", minimum: 0, default: 0 }
            }
        },
        default: {},
        label: "Application usage history",
        description: "Ranks frequently and recently launched applications higher in launcher search.",
        group: "search",
        order: 10,
        hidden: true
    }
};
