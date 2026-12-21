import QtQuick
import QtTest
import "../../src/features/home/widgets/clock/ClockConfig.js" as ClockConfig
import "../../src/features/home/widgets/clock/ClockFormat.js" as ClockFormat

TestCase {
    name: "WidgetClockFormat"

    // --- ClockConfig parsing ------------------------------------------------

    function test_config_text_uses_fallback_for_missing_values() {
        compare(ClockConfig.text({ mode: "digital" }, "mode", "cookie"), "digital");
        compare(ClockConfig.text({}, "mode", "cookie"), "cookie");
        compare(ClockConfig.text({ mode: "" }, "mode", "cookie"), "cookie");
        compare(ClockConfig.text(null, "mode", "cookie"), "cookie");
    }

    function test_config_bool_accepts_strings_and_typed_values() {
        compare(ClockConfig.bool({ flag: "true" }, "flag", false), true);
        compare(ClockConfig.bool({ flag: "1" }, "flag", false), true);
        compare(ClockConfig.bool({ flag: "yes" }, "flag", false), true);
        compare(ClockConfig.bool({ flag: "false" }, "flag", true), false);
        compare(ClockConfig.bool({ flag: "0" }, "flag", true), false);
        compare(ClockConfig.bool({ flag: true }, "flag", false), true);
        compare(ClockConfig.bool({ flag: false }, "flag", true), false);
        // Anything unrecognized keeps the fallback instead of guessing.
        compare(ClockConfig.bool({ flag: "maybe" }, "flag", true), true);
    }

    function test_config_number_clamps_invalid_values() {
        compare(ClockConfig.number({ size: "42" }, "size", 10), 42);
        compare(ClockConfig.number({ size: 8 }, "size", 10), 8);
        compare(ClockConfig.number({ size: "abc" }, "size", 10), 10);
        compare(ClockConfig.number({}, "size", 10), 10);
    }

    // --- Time formatting ----------------------------------------------------

    function test_hour_format_detects_12_hour_patterns() {
        compare(ClockFormat.uses12Hour("hh:mm a"), true);
        compare(ClockFormat.uses12Hour("hh:mm A"), true);
        compare(ClockFormat.uses12Hour("HH:mm"), false);
        compare(ClockFormat.uses12Hour(""), false);
    }

    function test_hour_number_converts_24_to_12() {
        const midnight = new Date(2026, 0, 1, 0, 5);
        const afternoon = new Date(2026, 0, 1, 13, 5);
        const noon = new Date(2026, 0, 1, 12, 5);

        // 12-hour conversion only applies when the format asks for AM/PM.
        compare(ClockFormat.hourNumber(midnight, "hh a"), 12);
        compare(ClockFormat.hourNumber(afternoon, "hh a"), 1);
        compare(ClockFormat.hourNumber(noon, "hh a"), 12);
        compare(ClockFormat.hourNumber(afternoon, "HH"), 13);
        compare(ClockFormat.hourNumber(midnight, "hh"), 0);
    }

    function test_time_parts_match_the_clock_column() {
        // The numbers in the middle of the cookie dial.
        compare(ClockFormat.timeParts(new Date(2026, 0, 1, 22, 45), "hh:mm"), ["22", "45"]);
        compare(ClockFormat.timeParts(new Date(2026, 0, 1, 22, 45), "hh:mm a"), ["10", "45", "PM"]);
        compare(ClockFormat.timeParts(new Date(2026, 0, 1, 9, 5), "hh:mm a"), ["09", "05", "AM"]);
    }

    function test_hour_and_minute_strings_are_zero_padded() {
        const date = new Date(2026, 0, 1, 9, 4);
        compare(ClockFormat.hourString(date, "HH"), "09");
        compare(ClockFormat.minuteString(date), "04");
        compare(ClockFormat.pad2(7), "07");
        compare(ClockFormat.pad2(123), "123");
    }
}
