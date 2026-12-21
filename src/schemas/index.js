.pragma library

.import "appearance.js" as Appearance
.import "bar.js" as Bar
.import "calendar.js" as Calendar
.import "clipboard.js" as Clipboard
.import "home.js" as Home
.import "launcher.js" as Launcher
.import "media.js" as Media
.import "notifications.js" as Notifications
.import "screenrecording.js" as ScreenRecording
.import "session.js" as Session
.import "typography.js" as Typography
.import "wallpaper.js" as Wallpaper
.import "weather.js" as Weather

// Every settings namespace in the shell. Adding a namespace is one entry here
// plus one schema file; the store and the settings UI discover it.
const namespaces = {
    appearance: Appearance.schema,
    bar: Bar.schema,
    calendar: Calendar.schema,
    clipboard: Clipboard.schema,
    home: Home.schema,
    launcher: Launcher.schema,
    media: Media.schema,
    notifications: Notifications.schema,
    screenrecording: ScreenRecording.schema,
    session: Session.schema,
    typography: Typography.schema,
    wallpaper: Wallpaper.schema,
    weather: Weather.schema
};
