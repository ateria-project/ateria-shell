pragma Singleton

import QtQuick
import qs.features.bar
import qs.features.launcher
import qs.features.wallpaper
import qs.platform.media
import qs.platform.notifications
import qs.platform.screenrecording
import qs.platform.session
import qs.platform.settings
import qs.platform.theme
import qs.platform.weather
import qs.theme

QtObject {
    property bool initialized: false

    function initialize() {
        if (initialized)
            return;

        initialized = true;

        // All active schemas must be registered before SettingsService.load().
        // Unknown JSON keys are removed during reconciliation, so omitting a
        // schema here will remove its persisted settings.
        let registrationSucceeded = true;
        registrationSucceeded = SettingsService.registerSchema("media", MediaSettings.schema) && registrationSucceeded;
        registrationSucceeded = SettingsService.registerSchema("notifications", NotificationSettings.schema) && registrationSucceeded;
        registrationSucceeded = SettingsService.registerSchema("bar", BarSettings.schema) && registrationSucceeded;
        registrationSucceeded = SettingsService.registerSchema("launcher", LauncherSettings.schema) && registrationSucceeded;
        registrationSucceeded = SettingsService.registerSchema("wallpaper", WallpaperSettings.schema) && registrationSucceeded;
        registrationSucceeded = SettingsService.registerSchema("appearance", AppearanceSettings.schema) && registrationSucceeded;
        registrationSucceeded = SettingsService.registerSchema("typography", TypographySettings.schema) && registrationSucceeded;
        registrationSucceeded = SettingsService.registerSchema("weather", WeatherSettings.schema) && registrationSucceeded;
        registrationSucceeded = SettingsService.registerSchema("session", SessionSettings.schema) && registrationSucceeded;
        registrationSucceeded = SettingsService.registerSchema("screenrecording", ScreenRecorderSettings.schema) && registrationSucceeded;

        if (!registrationSucceeded) {
            console.error("SettingsBootstrap: schema registration failed");
            return;
        }

        SettingsService.load();
    }
}
