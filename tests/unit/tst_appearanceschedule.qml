import QtQuick
import QtTest
import "../../src/services/theme/AppearanceSchedule.js" as Schedule

TestCase {
    name: "AppearanceSchedule"

    function test_parse_time() {
        compare(Schedule.parseTime("07:00"), 7 * 3600);
        compare(Schedule.parseTime("19:30"), 19 * 3600 + 30 * 60);
        compare(Schedule.parseTime("24:00"), -1);
        compare(Schedule.parseTime("7:0"), -1);
        compare(Schedule.parseTime("abc"), -1);
    }

    function test_day_window() {
        // Light 07:00, dark 19:00.
        compare(Schedule.resolve(8 * 3600, "07:00", "19:00").dark, false);
        compare(Schedule.resolve(20 * 3600, "07:00", "19:00").dark, true);
        compare(Schedule.resolve(23 * 3600, "07:00", "19:00").dark, true);
    }

    function test_overnight_window() {
        // Dark 22:00, light 06:00.
        compare(Schedule.resolve(23 * 3600, "06:00", "22:00").dark, true);
        compare(Schedule.resolve(2 * 3600, "06:00", "22:00").dark, true);
        compare(Schedule.resolve(12 * 3600, "06:00", "22:00").dark, false);
        compare(Schedule.resolve(7 * 3600, "06:00", "22:00").dark, false);
    }

    function test_delay_points_to_next_boundary() {
        const result = Schedule.resolve(8 * 3600, "07:00", "19:00");
        compare(result.dark, false);
        compare(result.delaySeconds, 11 * 3600);
    }

    function test_invalid_times_fall_back_to_dark() {
        compare(Schedule.resolve(12 * 3600, "bad", "19:00").dark, true);
        compare(Schedule.resolve(12 * 3600, "07:00", "07:00").dark, true);
    }
}
