import QtQuick
import QtTest
import "../../src/core/settings/SettingsSchema.js" as Schema
import "../../src/schemas/media.js" as Media

TestCase {
    name: "MediaSettingsSchema"

    function test_inactiveVisibilitySettings() {
        const settings = Media.schema;

        verify("hideWhenInactive" in settings);
        compare(settings.hideWhenInactive.type, "bool");
        compare(settings.hideWhenInactive.default, true);

        verify("inactiveTimeout" in settings);
        compare(settings.inactiveTimeout.type, "int");
        compare(settings.inactiveTimeout.minimum, 1);
        compare(settings.inactiveTimeout.default, 300);
    }

    function test_defaultsValidate() {
        for (const key of Object.keys(Media.schema)) {
            const definition = Media.schema[key];
            const result = Schema.validate(definition, Schema.defaultValue(definition), true);
            verify(result.valid, "default for " + key + " must validate");
        }
    }

    function test_filterListsAreEditable() {
        for (const key of ["applications", "browserMusicSites", "preferredMusicApplications", "browserApplications"]) {
            compare(Media.schema[key].type, "list");
            compare(Media.schema[key].items.type, "string");
        }
    }
}
