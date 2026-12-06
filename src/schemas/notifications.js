.pragma library

const schema = {
    doNotDisturb: {
        type: "bool",
        default: false,
        label: "Do not disturb",
        description: "Silence notification popups while keeping the notification history.",
        group: "notifications",
        order: 10
    },
    showOnLockScreen: {
        type: "bool",
        default: false,
        label: "Show on lock screen",
        description: "Allow notification content to appear while the session is locked.",
        group: "notifications",
        order: 20
    }
};
