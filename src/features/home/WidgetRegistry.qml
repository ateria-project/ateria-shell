pragma Singleton

import QtQuick
import "widgets"
import "widgets/clock"
import "widgets/media"
import "widgets/usercard"
import "widgets/weather"

// The widget catalog. Adding a widget is one definition here plus its QML
// file; persisted layouts only store the type id.
QtObject {
    id: root

    readonly property WidgetDefinition media: WidgetDefinition {
        type: "media"
        name: qsTr("Media")
        description: qsTr("Now playing artwork, title and transport controls.")
        icon: "music_note"
        defaultWidth: 16
        defaultHeight: 8
        minWidth: 4
        minHeight: 4
        maxWidth: 32
        maxHeight: 16
        content: Component { MediaCardWidget {} }
    }

    readonly property WidgetDefinition calendar: WidgetDefinition {
        type: "calendar"
        name: qsTr("Calendar")
        description: qsTr("This month at a glance, with events and holidays marked.")
        icon: "calendar_month"
        defaultWidth: 16
        defaultHeight: 12
        minWidth: 4
        minHeight: 4
        maxWidth: 24
        maxHeight: 20
        content: Component { CalendarWidget {} }
    }

    readonly property WidgetDefinition imageCard: WidgetDefinition {
        type: "imageCard"
        name: qsTr("Image card")
        description: qsTr("A rounded image card. Drop an image onto it to set it.")
        icon: "photo_size_select_large"
        defaultWidth: 8
        defaultHeight: 4
        minWidth: 4
        minHeight: 4
        maxWidth: 12
        maxHeight: 8
        settings: [
            { key: "path", label: qsTr("Image path"), type: "string", defaultValue: "" }
        ]
        content: Component { ImageCardWidget {} }
    }

    readonly property WidgetDefinition sticker: WidgetDefinition {
        type: "sticker"
        name: qsTr("Sticker")
        description: qsTr("A rotatable image with a colored outline. Drop an image onto it.")
        icon: "sticker"
        defaultWidth: 8
        defaultHeight: 8
        minWidth: 2
        minHeight: 2
        maxWidth: 16
        maxHeight: 16
        settings: [
            { key: "path", label: qsTr("Image path"), type: "string", defaultValue: "" },
            { key: "rotation", label: qsTr("Rotation"), type: "int", minimum: -180, maximum: 180, defaultValue: 0 },
            { key: "outlineColor", label: qsTr("Outline color"), type: "color", defaultValue: "#ffffff" },
            { key: "outlineWidth", label: qsTr("Outline width"), type: "int", minimum: 0, maximum: 24, defaultValue: 8 }
        ]
        content: Component { StickerWidget {} }
    }

    readonly property WidgetDefinition resources: WidgetDefinition {
        type: "resources"
        name: qsTr("Resources")
        description: qsTr("CPU, memory and battery or disk usage cards.")
        icon: "monitor_heart"
        defaultWidth: 12
        defaultHeight: 4
        minWidth: 8
        minHeight: 4
        maxWidth: 12
        maxHeight: 12
        settings: [
            { key: "vertical", label: qsTr("Vertical layout"), type: "bool", defaultValue: false }
        ]
        content: Component { ResourcesWidget {} }
    }

    readonly property WidgetDefinition customImage: WidgetDefinition {
        type: "customImage"
        name: qsTr("Custom image")
        description: qsTr("An image clipped to a Material shape. Drop an image onto it.")
        icon: "image"
        defaultWidth: 8
        defaultHeight: 8
        minWidth: 4
        minHeight: 4
        maxWidth: 16
        maxHeight: 16
        settings: [
            { key: "path", label: qsTr("Image path"), type: "string", defaultValue: "" },
            {
                key: "shape",
                label: qsTr("Shape"),
                type: "enum",
                defaultValue: "Cookie4Sided",
                options: [
                    { id: "Cookie4Sided", label: qsTr("Cookie 4-sided") },
                    { id: "Cookie6Sided", label: qsTr("Cookie 6-sided") },
                    { id: "Cookie12Sided", label: qsTr("Cookie 12-sided") },
                    { id: "Gem", label: qsTr("Gem") },
                    { id: "Sunny", label: qsTr("Sunny") },
                    { id: "Clover4Leaf", label: qsTr("Clover") },
                    { id: "Heart", label: qsTr("Heart") },
                    { id: "Circle", label: qsTr("Circle") },
                    { id: "Square", label: qsTr("Square") }
                ]
            }
        ]
        content: Component { CustomImageWidget {} }
    }

    readonly property WidgetDefinition notes: WidgetDefinition {
        type: "notes"
        name: qsTr("Notes")
        description: qsTr("Sticky notes with a list and an editor.")
        icon: "note_stack_add"
        defaultWidth: 8
        defaultHeight: 8
        minWidth: 8
        minHeight: 8
        maxWidth: 16
        maxHeight: 16
        content: Component { NotesWidget {} }
    }

    readonly property WidgetDefinition todo: WidgetDefinition {
        type: "todo"
        name: qsTr("To-do")
        description: qsTr("A task list with completion and deletion.")
        icon: "add_task"
        defaultWidth: 8
        defaultHeight: 8
        minWidth: 8
        minHeight: 8
        maxWidth: 16
        maxHeight: 16
        content: Component { TodoWidget {} }
    }

    readonly property WidgetDefinition timers: WidgetDefinition {
        type: "timers"
        name: qsTr("Timers")
        description: qsTr("Pomodoro, stopwatch and countdown cards.")
        icon: "timer"
        defaultWidth: 12
        defaultHeight: 4
        minWidth: 8
        minHeight: 4
        maxWidth: 12
        maxHeight: 12
        settings: [
            { key: "vertical", label: qsTr("Vertical layout"), type: "bool", defaultValue: false }
        ]
        content: Component { TimerWidget {} }
    }

    readonly property WidgetDefinition clock: WidgetDefinition {
        type: "clock"
        name: qsTr("Clock")
        description: qsTr("A large desktop clock: cookie dial, digital, daily or pixel faces.")
        icon: "schedule"
        defaultWidth: 16
        defaultHeight: 12
        minWidth: 4
        minHeight: 4
        maxWidth: 32
        maxHeight: 24
        settings: [
            {
                key: "style",
                label: qsTr("Style"),
                type: "enum",
                defaultValue: "cookie",
                options: [
                    { id: "cookie", label: qsTr("Cookie dial") },
                    { id: "digital", label: qsTr("Digital") },
                    { id: "daily", label: qsTr("Daily") },
                    { id: "pixel", label: qsTr("Pixel") }
                ]
            },
            { key: "timeFormat", label: qsTr("Time format"), type: "string", defaultValue: "hh:mm" },
            { key: "dateFormat", label: qsTr("Date format"), type: "string", defaultValue: "ddd, dd/MM" },
            { key: "secondPrecision", label: qsTr("Show seconds"), type: "bool", defaultValue: false },
            { key: "showDate", label: qsTr("Show date"), type: "bool", defaultValue: true },
            { key: "animateChange", label: qsTr("Animate digits"), type: "bool", defaultValue: true },
            { key: "adaptiveAlignment", label: qsTr("Adaptive alignment"), type: "bool", defaultValue: true },
            { key: "digitalOrientation", label: qsTr("Digital orientation"), type: "enum", defaultValue: "auto", options: [
                { id: "auto", label: qsTr("Automatic") },
                { id: "horizontal", label: qsTr("Horizontal") },
                { id: "vertical", label: qsTr("Vertical") }
            ] },
            { key: "dailyVariant", label: qsTr("Daily variant"), type: "enum", defaultValue: "badge", options: [
                { id: "badge", label: qsTr("Badge") },
                { id: "morning", label: qsTr("Morning") },
                { id: "script", label: qsTr("Script") },
                { id: "bold", label: qsTr("Bold") }
            ] },
            { key: "pixelOrientation", label: qsTr("Pixel orientation"), type: "enum", defaultValue: "auto", options: [
                { id: "auto", label: qsTr("Automatic") },
                { id: "horizontal", label: qsTr("Horizontal") },
                { id: "vertical", label: qsTr("Vertical") }
            ] },
            { key: "cookieSides", label: qsTr("Cookie sides"), type: "int", minimum: 3, maximum: 28, defaultValue: 14 },
            { key: "cookieDialStyle", label: qsTr("Dial marks"), type: "enum", defaultValue: "full", options: [
                { id: "none", label: qsTr("None") },
                { id: "dots", label: qsTr("Dots") },
                { id: "numbers", label: qsTr("Numbers") },
                { id: "full", label: qsTr("Full") }
            ] },
            { key: "cookieUseSineCookie", label: qsTr("Sine cookie"), type: "bool", defaultValue: false },
            { key: "cookieConstantlyRotate", label: qsTr("Rotate cookie"), type: "bool", defaultValue: false },
            { key: "cookieTimeIndicators", label: qsTr("Digits in the middle"), type: "bool", defaultValue: true },
            { key: "cookieHourMarks", label: qsTr("Hour marks"), type: "bool", defaultValue: false },
            { key: "quoteEnable", label: qsTr("Show quote"), type: "bool", defaultValue: false },
            { key: "quoteText", label: qsTr("Quote"), type: "string", defaultValue: "" }
        ]
        content: Component { ClockWidget {} }
    }

    readonly property WidgetDefinition weather: WidgetDefinition {
        type: "weather"
        name: qsTr("Weather")
        description: qsTr("Current conditions and the local forecast.")
        icon: "partly_cloudy_day"
        defaultWidth: 8
        defaultHeight: 10
        minWidth: 4
        minHeight: 4
        maxWidth: 14
        maxHeight: 18
        settings: [
            {
                key: "layout",
                label: qsTr("Layout"),
                type: "enum",
                defaultValue: "auto",
                options: [
                    { id: "auto", label: qsTr("Automatic") },
                    { id: "1x1", label: qsTr("Compact") },
                    { id: "1x2", label: qsTr("Wide") },
                    { id: "2x2", label: qsTr("Square") },
                    { id: "1x3", label: qsTr("Tall") },
                    { id: "2x3", label: qsTr("Large") }
                ]
            }
        ]
        content: Component { WeatherWidget {} }
    }

    readonly property WidgetDefinition userCard: WidgetDefinition {
        type: "userCard"
        name: qsTr("User card")
        description: qsTr("Greeting, avatar, date and quick session actions.")
        icon: "person"
        defaultWidth: 8
        defaultHeight: 10
        minWidth: 2
        minHeight: 4
        maxWidth: 16
        maxHeight: 14
        content: Component { UserCardWidget {} }
    }

    readonly property var all: [root.media, root.calendar, root.imageCard,
        root.sticker, root.resources, root.customImage, root.notes, root.todo,
        root.timers, root.clock, root.weather, root.userCard]
    readonly property var byType: ({
        "media": root.media,
        "calendar": root.calendar,
        "imageCard": root.imageCard,
        "sticker": root.sticker,
        "resources": root.resources,
        "customImage": root.customImage,
        "notes": root.notes,
        "todo": root.todo,
        "timers": root.timers,
        "clock": root.clock,
        "weather": root.weather,
        "userCard": root.userCard
    })

    function find(type): var {
        return root.byType[String(type ?? "")] ?? null;
    }
}
