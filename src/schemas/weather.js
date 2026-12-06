.pragma library

const schema = {
    enabled: {
        type: "bool",
        default: true,
        label: "Show weather",
        description: "Displays current conditions to the right of the clock.",
        group: "weather",
        order: 10
    },
    location: {
        type: "string",
        default: "",
        placeholder: "Auto-detect",
        label: "Location",
        description: "City name used for the forecast. Leave empty to detect the location from your IP address.",
        group: "weather",
        order: 20
    },
    units: {
        type: "enum",
        default: "metric",
        options: [
            { id: "metric", label: "Metric (°C)" },
            { id: "imperial", label: "Imperial (°F)" }
        ],
        label: "Units",
        description: "Temperature unit used in the bar and forecast.",
        group: "weather",
        order: 30
    },
    forecastDays: {
        type: "int",
        minimum: 1,
        maximum: 10,
        stepSize: 1,
        default: 8,
        label: "Forecast days",
        description: "Number of daily forecast cards shown in the weather panel.",
        group: "weather",
        order: 35
    },
    refreshMinutes: {
        type: "int",
        minimum: 5,
        maximum: 240,
        stepSize: 5,
        default: 30,
        label: "Refresh interval",
        description: "Minutes between forecast updates.",
        group: "weather",
        order: 40
    }
};
