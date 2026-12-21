.pragma library

// Notes file format, kept pure so it can be unit tested without QML.
// Accepts both the versioned object and the legacy bare array.

function parse(text) {
    const raw = String(text ?? "").trim();
    if (raw.length === 0)
        return { items: [], corrupt: false };

    try {
        const parsed = JSON.parse(raw);
        const items = Array.isArray(parsed) ? parsed : (parsed ? parsed.notes : []);
        return {
            items: Array.isArray(items)
                ? items.filter(note => note && typeof note === "object")
                : [],
            corrupt: false
        };
    } catch (error) {
        return { items: [], corrupt: true };
    }
}

function serialize(list) {
    return JSON.stringify({
        version: 1,
        notes: Array.isArray(list) ? list : []
    }, null, 2) + "\n";
}
