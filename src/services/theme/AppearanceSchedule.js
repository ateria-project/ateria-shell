.pragma library

// Resolve a light/dark schedule. Pure logic, unit tested independently.
function parseTime(value) {
    const text = String(value ?? "").trim();
    const match = /^(\d{1,2}):(\d{2})$/.exec(text);
    if (!match)
        return -1;

    const hours = Number(match[1]);
    const minutes = Number(match[2]);
    if (hours < 0 || hours > 23 || minutes < 0 || minutes > 59)
        return -1;
    return hours * 3600 + minutes * 60;
}

function resolve(secondsSinceMidnight, lightStart, darkStart) {
    const light = parseTime(lightStart);
    const dark = parseTime(darkStart);
    const now = Math.max(0, Math.min(86399, Number(secondsSinceMidnight) || 0));

    if (light < 0 || dark < 0 || light === dark)
        return { dark: true, delaySeconds: 60 };

    // Dark window is [dark, light) when dark < light, otherwise it wraps
    // midnight: [dark, 86400) union [0, light).
    const inDark = dark < light
        ? (now >= dark && now < light)
        : (now >= dark || now < light);

    let nextBoundary;
    if (inDark) {
        nextBoundary = light > now ? light : light + 86400;
    } else {
        nextBoundary = dark > now ? dark : dark + 86400;
    }

    return {
        dark: inDark,
        delaySeconds: Math.max(1, nextBoundary - now)
    };
}
