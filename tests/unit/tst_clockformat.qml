import QtQuick
import QtTest
import "../../src/features/bar/ClockFormat.js" as ClockFormat

TestCase {
    name: "ClockFormat"

    readonly property var sampleDate: new Date(2026, 10, 30, 15, 4, 5)

    function options(overrides) {
        return Object.assign({
            "showDate": true,
            "dateOrder": "dayMonth",
            "showWeekday": false,
            "weekdayStyle": "short",
            "showDay": true,
            "showMonth": true,
            "monthStyle": "long",
            "showYear": false,
            "format24Hour": true,
            "showSeconds": false,
            "dateTimeSeparator": "   •   "
        }, overrides || {});
    }

    function test_24HourTime() {
        compare(ClockFormat.timeText(sampleDate, options({})), "15:04");
        compare(ClockFormat.timeText(sampleDate, options({ "showSeconds": true })), "15:04:05");
        compare(ClockFormat.timeText(sampleDate, options({ "format24Hour": false })), Qt.formatDateTime(sampleDate, "h:mm AP"));
    }

    function test_datePartsCanBeHidden() {
        compare(ClockFormat.dateText(sampleDate, options({ "monthStyle": "numeric" })), "30 11");
        compare(ClockFormat.dateText(sampleDate, options({ "showMonth": false })), "30");
        compare(ClockFormat.dateText(sampleDate, options({ "showDay": false, "monthStyle": "numeric" })), "11");
        compare(ClockFormat.dateText(sampleDate, options({ "showDay": false, "showMonth": false, "showYear": true })), "2026");
    }

    function test_dateOrder() {
        compare(ClockFormat.dateText(sampleDate, options({ "dateOrder": "monthDay", "monthStyle": "numeric" })), "11 30");

        const iso = options({
            "dateOrder": "yearMonthDay",
            "showYear": true
        });
        compare(ClockFormat.dateText(sampleDate, iso), "2026-11-30");
    }

    function test_weekdayIsComposedWithDate() {
        const output = ClockFormat.dateText(sampleDate, options({
            "showWeekday": true,
            "showYear": true
        }));
        const expected = Qt.formatDateTime(sampleDate, "ddd") + ", 30 "
            + Qt.formatDateTime(sampleDate, "MMMM") + " 2026";
        compare(output, expected);
    }

    function test_formatCombinesDateAndTime() {
        const output = ClockFormat.format(sampleDate, options({ "monthStyle": "numeric" }));
        compare(output, "30 11   •   15:04");
        compare(ClockFormat.format(sampleDate, options({
            "monthStyle": "numeric",
            "dateTimeSeparator": ""
        })), "30 11 15:04");
    }

    function test_hiddenDateLeavesNoSeparator() {
        compare(ClockFormat.format(sampleDate, options({ "showDate": false })), "15:04");
        compare(ClockFormat.format(sampleDate, options({
            "showDay": false,
            "showMonth": false,
            "showYear": false,
            "showWeekday": false
        })), "15:04");
    }
}
