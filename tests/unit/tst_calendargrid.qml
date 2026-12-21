import QtQuick
import QtTest
import "../../src/features/home/widgets/CalendarGrid.js" as CalendarGrid

TestCase {
    name: "CalendarGrid"

    readonly property var december2026: new Date(2026, 11, 1)
    readonly property var today: new Date(2026, 11, 21)

    function flat(weeks) {
        return weeks.reduce((all, week) => all.concat(week), []);
    }

    function test_matrix_is_six_full_weeks() {
        const weeks = CalendarGrid.monthMatrix(december2026, today);
        compare(weeks.length, 6);
        for (const week of weeks)
            compare(week.length, 7);
    }

    function test_matrix_starts_on_monday_and_pads_the_previous_month() {
        // 1 December 2026 is a Tuesday, so the first row starts on 30 Nov.
        const weeks = CalendarGrid.monthMatrix(december2026, today);
        compare(weeks[0][0].day, 30);
        compare(weeks[0][0].currentMonth, false);
        compare(weeks[0][1].day, 1);
        compare(weeks[0][1].currentMonth, true);
    }

    function test_today_is_marked_once_and_only_in_its_month() {
        const weeks = CalendarGrid.monthMatrix(december2026, today);
        const marked = flat(weeks).filter(cell => cell.isToday);
        compare(marked.length, 1);
        compare(marked[0].day, 21);

        const november = CalendarGrid.monthMatrix(new Date(2026, 10, 1), today);
        compare(flat(november).filter(cell => cell.isToday).length, 0);
    }

    function test_leap_february_has_29_days() {
        const weeks = CalendarGrid.monthMatrix(new Date(2028, 1, 1), new Date(2028, 1, 10));
        const februaryDays = flat(weeks).filter(cell => cell.currentMonth);
        compare(februaryDays.length, 29);
    }

    function test_month_starting_on_sunday_gets_six_leading_cells() {
        // 1 November 2026 is a Sunday: Monday-first grid pads six days.
        const weeks = CalendarGrid.monthMatrix(new Date(2026, 10, 1), today);
        compare(weeks[0][0].currentMonth, false);
        compare(weeks[0][6].day, 1);
        compare(weeks[0][6].currentMonth, true);
    }

    function test_current_week_contains_today() {
        const week = CalendarGrid.currentWeek(december2026, today);
        verify(week.some(cell => cell.isToday));
    }

    function test_current_week_falls_back_to_the_first_week() {
        const week = CalendarGrid.currentWeek(new Date(2026, 10, 1), today);
        compare(week[0].day, CalendarGrid.monthMatrix(new Date(2026, 10, 1), today)[0][0].day);
    }
}
