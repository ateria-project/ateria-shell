.pragma library

// Wall-clock helpers for scheduled appearance changes. Keeping this pure makes
// the wrap-around cases testable without a running shell.

const secondsPerDay = 24 * 60 * 60;
const defaultLightStart = "07:00";
const defaultDarkStart = "19:00";

function parseTime(value) {
    const match = /^(\d{1,2}):(\d{2})$/.exec(String(value ?? "").trim());
    if (match === null)
        return -1;

    const hours = Number(match[1]);
    const minutes = Number(match[2]);
    if (hours < 0 || hours > 23 || minutes < 0 || minutes > 59)
        return -1;

    return hours * 3600 + minutes * 60;
}

function timeOrFallback(value, fallback) {
    const parsed = parseTime(value);
    return parsed >= 0 ? parsed : parseTime(fallback);
}

function normalizedSeconds(nowSeconds) {
    const whole = Math.floor(Number(nowSeconds));
    if (!isFinite(whole))
        return 0;

    return ((whole % secondsPerDay) + secondsPerDay) % secondsPerDay;
}

function isLightAt(nowSeconds, lightStartSeconds, darkStartSeconds) {
    const now = normalizedSeconds(nowSeconds);

    // Identical boundaries have no meaningful light window; prefer dark.
    if (lightStartSeconds === darkStartSeconds)
        return false;

    if (lightStartSeconds < darkStartSeconds)
        return now >= lightStartSeconds && now < darkStartSeconds;

    return now >= lightStartSeconds || now < darkStartSeconds;
}

function resolve(nowSeconds, lightStartText, darkStartText) {
    const lightStart = timeOrFallback(lightStartText, defaultLightStart);
    const darkStart = timeOrFallback(darkStartText, defaultDarkStart);
    const now = normalizedSeconds(nowSeconds);

    if (lightStart === darkStart)
        return { "dark": true, "delaySeconds": secondsPerDay };

    const light = isLightAt(now, lightStart, darkStart);
    const nextStart = light ? darkStart : lightStart;

    let delay = nextStart - now;
    if (delay <= 0)
        delay += secondsPerDay;

    return {
        "dark": !light,
        "delaySeconds": delay
    };
}
