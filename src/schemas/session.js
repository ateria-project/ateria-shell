.pragma library

const schema = {
    displayOffMinutes: {
        type: "int",
        default: 5,
        minimum: 0,
        maximum: 120,
        label: "Turn display off after",
        description: "Idle minutes before the display is powered off. Zero disables it.",
        group: "idle",
        order: 10
    },
    idleDimSeconds: {
        type: "int",
        default: 10,
        minimum: 0,
        maximum: 60,
        stepSize: 1,
        label: "Dim before idle off/sleep",
        description: "Seconds at minimum brightness before turning off the display or suspending. Zero disables it.",
        group: "idle",
        order: 15
    },
    lockMinutes: {
        type: "int",
        default: 10,
        minimum: 0,
        maximum: 120,
        label: "Lock after",
        description: "Idle minutes before the session locks. Zero disables automatic locking.",
        group: "idle",
        order: 20
    },
    suspendEnabled: {
        type: "bool",
        default: false,
        label: "Suspend when idle",
        description: "Suspend the machine after the suspend timeout.",
        group: "idle",
        order: 30
    },
    suspendMinutes: {
        type: "int",
        default: 30,
        minimum: 1,
        maximum: 240,
        label: "Suspend after",
        description: "Idle minutes before suspending.",
        group: "idle",
        order: 40
    },
    inhibitDuringPlayback: {
        type: "bool",
        default: true,
        label: "Stay awake during playback",
        description: "Do not lock or suspend while media is playing.",
        group: "inhibit",
        order: 50
    },
    inhibitDuringRecording: {
        type: "bool",
        default: true,
        label: "Stay awake during recording",
        description: "Do not lock or suspend while the screen is being recorded.",
        group: "inhibit",
        order: 60
    }
};
