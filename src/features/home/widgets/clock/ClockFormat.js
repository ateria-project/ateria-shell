.pragma library

// Time/date formatting shared by the clock family. Qt's localized string
// formatting stays in QML (`Qt.locale().toString`) because this library has no
// Qt object; these helpers cover the digits and parts the layouts need.

function uses12Hour(format) {
    return /a/i.test(String(format ?? ""));
}

function pad2(value) {
    return String(Math.max(0, Math.floor(Number(value) || 0))).padStart(2, "0");
}

function hourNumber(date, format) {
    const hour = date.getHours();
    if (!uses12Hour(format))
        return hour;
    const hour12 = hour % 12;
    return hour12 === 0 ? 12 : hour12;
}

function hourString(date, format) {
    return pad2(hourNumber(date, format));
}

function minuteString(date) {
    return pad2(date.getMinutes());
}

function secondString(date) {
    return pad2(date.getSeconds());
}

function meridiem(date) {
    return date.getHours() < 12 ? "AM" : "PM";
}

// Mirrors DateTime.time.split(/[: ]/) in the end4 source.
function timeParts(date, format) {
    const parts = [hourString(date, format), minuteString(date)];
    if (uses12Hour(format))
        parts.push(meridiem(date));
    return parts;
}

// H0, H1, M0, M1 used by the pixel clock.
function digits(date, format) {
    const hour = hourString(date, format);
    const minute = minuteString(date);
    return [hour.charAt(0), hour.charAt(1), minute.charAt(0), minute.charAt(1)];
}

// WMO weather codes (the target WeatherService) mapped to Material Symbols.
function weatherIcon(code, isNight) {
    const value = Number(code);
    if (!Number.isFinite(value) || value < 0)
        return isNight ? "clear_night" : "clear_day";
    if (value === 0)
        return isNight ? "clear_night" : "clear_day";
    if (value === 1 || value === 2)
        return isNight ? "partly_cloudy_night" : "partly_cloudy_day";
    if (value === 3)
        return "cloud";
    if (value === 45 || value === 48)
        return "foggy";
    if (value >= 51 && value <= 57)
        return "rainy";
    if (value >= 61 && value <= 67)
        return "rainy";
    if (value >= 71 && value <= 77)
        return "cloudy_snowing";
    if (value >= 80 && value <= 82)
        return "rainy";
    if (value === 85 || value === 86)
        return "cloudy_snowing";
    if (value >= 95)
        return "thunderstorm";
    return isNight ? "clear_night" : "clear_day";
}
