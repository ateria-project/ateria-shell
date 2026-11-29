import QtQuick
import QtTest
import "../platform/media/MediaSettings.qml" as MediaSettingsModule

TestCase {
    name: "MediaInactiveSettings"

    function test_mediaSettingsSchemaIncludesInactiveSettings() {
        const schema = MediaSettingsModule.MediaSettings.schema;

        verify("hideWhenInactive" in schema);
        compare(schema.hideWhenInactive.type, "bool");
        compare(schema.hideWhenInactive.defaultValue, false);

        verify("inactiveTimeout" in schema);
        compare(schema.inactiveTimeout.type, "int");
        compare(schema.inactiveTimeout.minimum, 1);
        compare(schema.inactiveTimeout.defaultValue, 10);
    }

    function test_mediaSettingsSchemaIncludesBrowserMediaFilter() {
        const schema = MediaSettingsModule.MediaSettings.schema;
        const settings = MediaSettingsModule.MediaSettings;

        verify("browserMediaFilter" in schema);
        compare(schema.browserMediaFilter.type, "enum");
        compare(schema.browserMediaFilter.defaultValue, settings.browserMusicOnly);
        compare(schema.browserMediaFilter.options.length, 3);

        verify("browserMusicSites" in schema);
        compare(schema.browserMusicSites.type, "list");
        verify(schema.browserMusicSites.defaultValue.includes("music.youtube.com"));
        verify(schema.browserMusicSites.defaultValue.includes("open.spotify.com"));
    }
}
