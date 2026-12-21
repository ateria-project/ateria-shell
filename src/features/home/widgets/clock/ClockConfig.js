.pragma library

// Widget config is persisted as a map of strings, but defaults may be typed.
// These helpers keep every clock subcomponent's option reads identical.

function text(config, key, fallback) {
    const value = config ? config[key] : undefined;
    if (value === undefined || value === null || value === "")
        return fallback;
    return String(value);
}

function bool(config, key, fallback) {
    const value = config ? config[key] : undefined;
    if (value === undefined || value === null || value === "")
        return fallback;
    if (typeof value === "boolean")
        return value;
    const normalized = String(value).toLowerCase();
    if (normalized === "true" || normalized === "1" || normalized === "yes")
        return true;
    if (normalized === "false" || normalized === "0" || normalized === "no")
        return false;
    return fallback;
}

function number(config, key, fallback) {
    const value = config ? config[key] : undefined;
    if (value === undefined || value === null || value === "")
        return fallback;
    const parsed = Number(value);
    return Number.isFinite(parsed) ? parsed : fallback;
}
