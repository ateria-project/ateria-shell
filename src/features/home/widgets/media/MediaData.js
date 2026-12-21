.pragma library

// Pure media helpers, kept out of the widget so they can be unit tested.

function normalizeArtworkUrl(url) {
    const value = String(url ?? "");
    if (value.length === 0)
        return "";
    if (value.startsWith("data:") || value.startsWith("file:/"))
        return value;
    if (value.startsWith("/"))
        return "file://" + value;
    return value;
}
