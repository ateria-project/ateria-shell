import QtQuick
import QtTest
import "../../src/services/calendar/CalendarHolidayParser.js" as Parser

TestCase {
    name: "CalendarHolidayParser"

    function payload() {
        return [
            {
                "date": "2026-01-01",
                "name": "New Year's Day",
                "countryCode": "US",
                "nationalHoliday": true,
                "holidayTypes": ["Public", "Bank"]
            },
            {
                "date": "2026-04-03",
                "name": "Good Friday",
                "countryCode": "US",
                "nationalHoliday": false,
                "holidayTypes": ["Public"]
            },
            {
                "date": "2026-07-04",
                "name": "Independence Day",
                "countryCode": "US",
                "nationalHoliday": true,
                "holidayTypes": ["Public"]
            },
            {
                "date": "2026-07-04",
                "name": "Independence Day",
                "countryCode": "US",
                "nationalHoliday": true,
                "holidayTypes": ["Public", "Bank"]
            }
        ];
    }

    function test_normalizes_national_public_holidays() {
        const holidays = Parser.normalize(payload(), "US", 2026, false);
        compare(holidays.length, 2);
        compare(holidays[0].date, "2026-01-01");
        compare(holidays[1].date, "2026-07-04");
        compare(holidays[1].name, "Independence Day");
        compare(holidays[1].month, 6);
        compare(holidays[1].day, 4);
    }

    function test_can_include_bank_holidays() {
        const holidays = Parser.normalize(payload(), "US", 2026, true);
        compare(holidays.length, 2);
        verify(holidays[0].types.includes("Bank"));
    }

    function test_groups_and_filters_by_month() {
        const holidays = Parser.normalize(payload(), "US", 2026, false);
        const grouped = Parser.groupByDate(holidays);
        compare(grouped["2026-07-04"].length, 1);
        compare(Parser.forMonth(holidays, 2026, 0).length, 1);
        compare(Parser.forMonth(holidays, 2026, 6).length, 1);
        compare(Parser.forMonth(holidays, 2026, 5).length, 0);
    }

    function test_locale_country_detection() {
        compare(Parser.countryFromLocale("en_US"), "US");
        compare(Parser.countryFromLocale("id-ID"), "ID");
        compare(Parser.countryFromLocale("C"), "");
        compare(Parser.countryFromLocale(""), "");
    }

    function test_accepts_legacy_v3_shape() {
        const holidays = Parser.normalize([
            {
                "date": "2024-01-01",
                "localName": "Tahun Baru Masehi",
                "name": "New Year's Day",
                "countryCode": "ID",
                "global": true,
                "types": ["Public"]
            }
        ], "ID", 2024, false);
        compare(holidays.length, 1);
        compare(holidays[0].name, "New Year's Day");
    }

    function test_rejects_invalid_dates() {
        const holidays = Parser.normalize([
            { "date": "not-a-date", "name": "Bad", "nationalHoliday": true, "holidayTypes": ["Public"] },
            { "date": "2025-01-01", "name": "Wrong year", "nationalHoliday": true, "holidayTypes": ["Public"] }
        ], "US", 2026, false);
        compare(holidays.length, 0);
    }
}
