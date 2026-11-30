.pragma library

// cliphist renders binary entries as:
//   [[ binary data 178 KiB png 690x458 ]]
const binaryPattern = /^\[\[ binary data (.*?) ([^\s\]]+) (\d+)x(\d+) \]\]$/;

// Formats Qt can decode into a preview. Everything else is still listed
// (with its type information) but is not worth asking the thumbnailer to try.
const mediaFormats = {
    "png": true,
    "jpeg": true,
    "gif": true,
    "webp": true,
    "bmp": true,
    "tiff": true,
    "avif": true,
    "heic": true
};

function normalizeFormat(value) {
    const format = String(value || "").toLowerCase();
    return format === "jpg" ? "jpeg" : format;
}

function parseEntry(id, preview) {
    const entry = {
        "id": id,
        "preview": preview,
        "rawLine": "",
        "kind": "text",
        "mediaFormat": "",
        "mediaSize": "",
        "mediaWidth": 0,
        "mediaHeight": 0
    };

    const match = binaryPattern.exec(preview);
    if (match === null)
        return entry;

    const format = normalizeFormat(match[2]);
    entry.kind = mediaFormats[format] === true ? "image" : "binary";
    entry.mediaFormat = format;
    entry.mediaSize = match[1];
    entry.mediaWidth = Number(match[3]) || 0;
    entry.mediaHeight = Number(match[4]) || 0;
    return entry;
}

function parseList(text) {
    const entries = [];
    const lines = String(text || "").split(/\r?\n/);

    for (const line of lines) {
        if (line.trim().length === 0)
            continue;

        const separator = line.indexOf("\t");
        if (separator <= 0)
            continue;

        const id = line.slice(0, separator).trim();
        const preview = line.slice(separator + 1);
        if (id.length === 0)
            continue;

        const entry = parseEntry(id, preview);
        entry.rawLine = line;
        entries.push(entry);
    }

    return entries;
}
