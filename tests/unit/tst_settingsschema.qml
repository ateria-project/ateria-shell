import QtQuick
import QtTest
import "../../src/core/settings/SettingsSchema.js" as Schema
import "../../src/schemas/appearance.js" as Appearance
import "../../src/schemas/bar.js" as Bar
import "../../src/schemas/calendar.js" as Calendar
import "../../src/schemas/clipboard.js" as Clipboard
import "../../src/schemas/launcher.js" as Launcher
import "../../src/schemas/media.js" as Media
import "../../src/schemas/notifications.js" as Notifications
import "../../src/schemas/screenrecording.js" as ScreenRecording
import "../../src/schemas/session.js" as Session
import "../../src/schemas/typography.js" as Typography
import "../../src/schemas/wallpaper.js" as Wallpaper
import "../../src/schemas/weather.js" as Weather

TestCase {
    name: "SettingsSchema"

    function test_defaults_are_valid() {
        const schemas = [
            Calendar.schema,
            Appearance.schema, Bar.schema, Clipboard.schema, Launcher.schema,
            Media.schema, Notifications.schema, ScreenRecording.schema,
            Session.schema, Typography.schema, Wallpaper.schema, Weather.schema
        ];
        for (const namespace of schemas) {
            for (const key of Object.keys(namespace)) {
                const definition = namespace[key];
                const result = Schema.validate(definition, Schema.defaultValue(definition), true);
                verify(result.valid, "default for " + key + " must validate");
            }
        }
    }

    function test_bar_layout_defaults() {
        compare(Bar.schema.layout.default, "original");
    }

    function test_calendar_holiday_defaults() {
        compare(Calendar.schema.showHolidays.default, true);
        compare(Calendar.schema.countryCode.default, "");
        compare(Calendar.schema.includeBankHolidays.default, false);
    }

    function test_visualizer_defaults() {
        compare(Wallpaper.schema.visualizerPreset.default, "balanced");
        compare(Wallpaper.schema.visualizerMaxHeight.default, 14);
        compare(Wallpaper.schema.visualizerRefreshRate.default, 60);
        compare(Wallpaper.schema.visualizerBarCount.default, 96);
        compare(Wallpaper.schema.visualizerOnlyWithMedia.default, false);
    }

    function test_bool_rejects_non_bool() {
        compare(Schema.validate({ type: "bool" }, true, true).valid, true);
        compare(Schema.validate({ type: "bool" }, "true", true).valid, false);
        compare(Schema.validate({ type: "bool" }, 1, true).valid, false);
    }

    function test_int_clamps_and_rounds() {
        const definition = { type: "int", minimum: 28, maximum: 64 };
        compare(Schema.validate(definition, 38.4, false).value, 38);
        compare(Schema.validate(definition, 10, true).value, 28);
        compare(Schema.validate(definition, 100, true).value, 64);
        compare(Schema.validate(definition, 38.4, true).valid, false);
    }

    function test_enum_only_accepts_declared_ids() {
        const definition = { type: "enum", options: [{ id: "a", label: "A" }, { id: "b", label: "B" }] };
        compare(Schema.validate(definition, "a", true).valid, true);
        compare(Schema.validate(definition, "c", true).valid, false);
        compare(Schema.validate(definition, 0, true).valid, false);
    }

    function test_string_and_list() {
        compare(Schema.validate({ type: "string" }, "x", true).valid, true);
        compare(Schema.validate({ type: "string" }, 1, true).valid, false);

        const list = { type: "list", items: { type: "string" } };
        compare(Schema.validate(list, ["a", "b"], true).valid, true);
        compare(Schema.validate(list, ["a", 2], true).valid, false);
        compare(Schema.validate(list, "a", true).valid, false);
    }

    function test_map_validates_values() {
        const definition = {
            type: "map",
            values: {
                type: "object",
                properties: {
                    count: { type: "int", minimum: 1 },
                    lastLaunched: { type: "real", minimum: 0 }
                }
            }
        };
        const result = Schema.validate(definition, {
            "desktop:firefox": { count: 2, lastLaunched: 10.5 }
        }, true);
        compare(result.valid, true);
        compare(result.value["desktop:firefox"].count, 2);
        compare(Schema.validate(definition, { "desktop:firefox": { count: 2.5 } }, true).valid, false);
        compare(Schema.validate(definition, ["desktop:firefox"], true).valid, false);
    }

    function test_clone_is_independent() {
        const definition = { type: "list", default: ["a", "b"], items: { type: "string" } };
        const first = Schema.defaultValue(definition);
        first.push("c");
        const second = Schema.defaultValue(definition);
        compare(second.length, 2);
    }
}
