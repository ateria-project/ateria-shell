import QtQuick
import QtTest
import "../platform/theme/AppearanceSchedule.js" as AppearanceSchedule

TestCase {
    name: "AppearanceSchedule"

    function test_parsesValidTimes() {
        compare(AppearanceSchedule.parseTime("07:00"), 7 * 3600);
        compare(AppearanceSchedule.parseTime("7:05"), 7 * 3600 + 5 * 60);
        compare(AppearanceSchedule.parseTime("23:59"), 23 * 3600 + 59 * 60);
    }

    function test_rejectsMalformedTimes() {
        compare(AppearanceSchedule.parseTime("24:00"), -1);
        compare(AppearanceSchedule.parseTime("12:60"), -1);
        compare(AppearanceSchedule.parseTime("noon"), -1);
        compare(AppearanceSchedule.parseTime(""), -1);
    }

    function test_resolvesDaylightWindow() {
        const morning = AppearanceSchedule.resolve(6 * 3600, "07:00", "19:00");
        verify(morning.dark);
        compare(morning.delaySeconds, 3600);

        const noon = AppearanceSchedule.resolve(12 * 3600, "07:00", "19:00");
        verify(!noon.dark);
        compare(noon.delaySeconds, 7 * 3600);
    }

    function test_resolvesOvernightWindow() {
        const late = AppearanceSchedule.resolve(22 * 3600, "19:00", "07:00");
        verify(!late.dark);
        compare(late.delaySeconds, 9 * 3600);

        const early = AppearanceSchedule.resolve(3 * 3600, "19:00", "07:00");
        verify(!early.dark);
        compare(early.delaySeconds, 4 * 3600);
    }

    function test_boundariesUseTheNewScheme() {
        const lightBoundary = AppearanceSchedule.resolve(7 * 3600, "07:00", "19:00");
        verify(!lightBoundary.dark);
        compare(lightBoundary.delaySeconds, 12 * 3600);

        const darkBoundary = AppearanceSchedule.resolve(19 * 3600, "07:00", "19:00");
        verify(darkBoundary.dark);
        compare(darkBoundary.delaySeconds, 12 * 3600);
    }

    function test_invalidTimesFallBackToDefaults() {
        const result = AppearanceSchedule.resolve(6 * 3600, "not a time", "");
        verify(result.dark);
        compare(result.delaySeconds, 3600);
    }

    function test_identicalBoundariesStayDark() {
        const result = AppearanceSchedule.resolve(12 * 3600, "08:00", "08:00");
        verify(result.dark);
        compare(result.delaySeconds, 24 * 3600);
    }
}
