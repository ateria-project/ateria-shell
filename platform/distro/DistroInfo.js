.pragma library

function parse(text) {
    const values = {};
    const lines = String(text || "").split(/\r?\n/);

    for (const line of lines) {
        const trimmed = line.trim();
        if (trimmed.length === 0 || trimmed.startsWith("#"))
            continue;

        const separator = trimmed.indexOf("=");
        if (separator <= 0)
            continue;

        const key = trimmed.slice(0, separator).trim();
        if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(key))
            continue;

        let value = trimmed.slice(separator + 1).trim();
        if (value.length >= 2
                && ((value.startsWith("\"") && value.endsWith("\""))
                    || (value.startsWith("'") && value.endsWith("'")))) {
            value = value.slice(1, -1);
        }

        values[key] = value.replace(/\\(["'\\$`])/g, "$1");
    }

    return values;
}

function splitList(value) {
    return String(value || "").trim().split(/\s+/).filter(item => item.length > 0);
}

function iconNames(values) {
    const info = values || {};
    const names = [];
    const seen = {};

    function add(value) {
        const name = String(value || "").trim();
        const key = name.toLocaleLowerCase();
        if (name.length === 0 || seen[key])
            return;

        seen[key] = true;
        names.push(name);
    }

    add(info.LOGO);

    const identifiers = splitList(String(info.ID || "") + " " + String(info.ID_LIKE || ""));
    for (const identifier of identifiers) {
        if (identifier.length === 0)
            continue;

        add(identifier + "-logo");
        add("distributor-logo-" + identifier);
        add(identifier);
    }

    add("distributor-logo");
    add("start-here");
    return names;
}
