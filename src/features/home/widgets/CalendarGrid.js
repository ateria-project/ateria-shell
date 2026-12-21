.pragma library

// Date math for the calendar widget, kept free of QML so it can be unit
// tested. Weeks start on Monday, matching the widget's header.

function monthMatrix(viewDate, today) {
    const date = viewDate instanceof Date && !isNaN(viewDate) ? viewDate : new Date();
    const now = today instanceof Date && !isNaN(today) ? today : new Date();
    const year = date.getFullYear();
    const month = date.getMonth();
    const firstOfMonth = new Date(year, month, 1);
    const startOffset = (firstOfMonth.getDay() + 6) % 7;
    const daysInMonth = new Date(year, month + 1, 0).getDate();
    const daysInPrevMonth = new Date(year, month, 0).getDate();

    const cells = [];
    for (let index = 0; index < startOffset; index++) {
        cells.push({
            day: daysInPrevMonth - startOffset + index + 1,
            currentMonth: false,
            isToday: false
        });
    }

    for (let day = 1; day <= daysInMonth; day++) {
        cells.push({
            day: day,
            currentMonth: true,
            isToday: day === now.getDate()
                && month === now.getMonth()
                && year === now.getFullYear()
        });
    }

    let nextDay = 1;
    while (cells.length < 42)
        cells.push({ day: nextDay++, currentMonth: false, isToday: false });

    const weeks = [];
    for (let index = 0; index < cells.length; index += 7)
        weeks.push(cells.slice(index, index + 7));
    return weeks;
}

function currentWeek(viewDate, today) {
    const matrix = monthMatrix(viewDate, today);
    for (const week of matrix) {
        if (week.some(cell => cell.isToday))
            return week;
    }
    return matrix[0];
}
