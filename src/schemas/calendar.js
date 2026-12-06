.pragma library

const schema = {
    showHolidays: {
        type: "bool",
        default: true,
        label: "Show holidays",
        description: "Shows public holidays and holiday markers in the calendar.",
        group: "calendar",
        order: 10
    },
    countryCode: {
        type: "string",
        default: "",
        placeholder: "Auto",
        label: "Holiday country",
        description: "Two-letter country code such as US, GB, or ID. Leave empty to detect it automatically.",
        group: "calendar",
        order: 20
    },
    includeBankHolidays: {
        type: "bool",
        default: false,
        label: "Include bank holidays",
        description: "Also show holidays marked as bank holidays by the holiday source.",
        group: "calendar",
        order: 30
    }
};
