.pragma library

// Pure helpers for deciding which MPRIS players the media widget may show.
// Kept separate from MprisService.qml so the browser content filter can be
// tested without a running MPRIS bus.

function metadataText(value) {
    if (value === null || value === undefined)
        return "";

    // D-Bus string arrays (for example xesam:artist) arrive as array-like
    // values, but scalar metadata may also be an object with a length.
    if (typeof value !== "string" && typeof value.length === "number") {
        let text = "";
        for (let index = 0; index < value.length; ++index) {
            const item = String(value[index] ?? "").trim();
            if (item.length > 0)
                text = text.length > 0 ? text + " " + item : item;
        }
        return text;
    }

    return String(value).trim();
}

function metadataValue(metadata, key) {
    if (metadata === null || metadata === undefined)
        return "";

    return metadataText(metadata[key]);
}

function matchesHint(value, hints) {
    const haystack = String(value ?? "").toLowerCase();
    if (hints === null || hints === undefined)
        return false;

    for (const hint of hints) {
        const needle = String(hint ?? "").trim().toLowerCase();
        if (needle.length > 0 && haystack.includes(needle))
            return true;
    }

    return false;
}

// Chromium-based browsers do not expose `xesam:url`, so a page URL is only
// available from some players (e.g. Firefox). When it is present it gives an
// exact site match; otherwise music sites are recognised by the album
// metadata they publish, which ordinary videos and social posts omit.
function looksLikeMusic(metadata, musicSites) {
    const url = metadataValue(metadata, "xesam:url");
    if (url.length > 0)
        return matchesHint(url, musicSites);

    return metadataValue(metadata, "xesam:album").length > 0;
}
