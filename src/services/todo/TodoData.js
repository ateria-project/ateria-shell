.pragma library

// To-do file format, kept pure so it can be unit tested without QML.
// Entries are normalized to { content: string, done: bool }.

function normalize(item) {
    if (!item || typeof item !== "object")
        return null;
    const content = String(item.content ?? "").trim();
    if (content.length === 0)
        return null;
    return { content: content, done: item.done === true };
}

function parse(text) {
    const raw = String(text ?? "").trim();
    if (raw.length === 0)
        return { items: [], corrupt: false };

    try {
        const parsed = JSON.parse(raw);
        const items = Array.isArray(parsed) ? parsed : (parsed ? parsed.tasks : []);
        return {
            items: Array.isArray(items)
                ? items.map(normalize).filter(item => item !== null)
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
        tasks: Array.isArray(list) ? list : []
    }, null, 2) + "\n";
}
