.pragma library

// Builds the bar clock label from user settings. Keeping the formatting rules
// here makes the widget small and the behaviour easy to test.

function padded(value) {
    return value < 10 ? "0" + String(value) : String(value);
}

function validDate(date) {
    return date !== null
        && date !== undefined
        && typeof date.getTime === "function"
        && !isNaN(date.getTime());
}

function weekdayText(date, style) {
    return Qt.formatDateTime(date, style === "long" ? "dddd" : "ddd");
}

function monthText(date, style) {
    if (style === "numeric")
        return padded(date.getMonth() + 1);

    return Qt.formatDateTime(date, style === "short" ? "MMM" : "MMMM");
}

function dateText(date, options) {
    if (!validDate(date) || !options.showDate)
        return "";

    const weekday = options.showWeekday ? weekdayText(date, options.weekdayStyle) : "";
    let datePart = "";

    if (options.dateOrder === "yearMonthDay") {
        const parts = [];
        if (options.showYear)
            parts.push(String(date.getFullYear()));
        if (options.showMonth)
            parts.push(padded(date.getMonth() + 1));
        if (options.showDay)
            parts.push(padded(date.getDate()));
        datePart = parts.join("-");
    } else {
        const day = options.showDay ? String(date.getDate()) : "";
        const month = options.showMonth ? monthText(date, options.monthStyle) : "";
        const year = options.showYear ? String(date.getFullYear()) : "";
        const parts = options.dateOrder === "monthDay" ? [month, day, year] : [day, month, year];
        datePart = parts.filter(part => part.length > 0).join(" ");
    }

    if (weekday.length === 0)
        return datePart;
    if (datePart.length === 0)
        return weekday;

    return weekday + ", " + datePart;
}

function timeText(date, options) {
    if (!validDate(date))
        return "";

    const pattern = options.format24Hour
        ? (options.showSeconds ? "HH:mm:ss" : "HH:mm")
        : (options.showSeconds ? "h:mm:ss AP" : "h:mm AP");

    return Qt.formatDateTime(date, pattern);
}

function format(date, options) {
    const resolved = options || {};
    const datePart = dateText(date, resolved);
    const timePart = timeText(date, resolved);

    if (datePart.length === 0)
        return timePart;
    if (timePart.length === 0)
        return datePart;

    const separator = typeof resolved.dateTimeSeparator === "string" && resolved.dateTimeSeparator.length > 0
        ? resolved.dateTimeSeparator
        : " ";

    return datePart + separator + timePart;
}
