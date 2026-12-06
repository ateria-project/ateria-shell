.pragma library

// Schema validation and normalization. This file is deliberately pure so it
// can be unit-tested with qmltestrunner without constructing the shell.

function isPlainObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value);
}

function clone(value) {
    if (Array.isArray(value) || isPlainObject(value))
        return JSON.parse(JSON.stringify(value));
    return value;
}

function validEnum(def, value) {
    if (typeof value !== "string")
        return false;
    const options = def.options || [];
    for (let i = 0; i < options.length; ++i) {
        if (options[i] && options[i].id === value)
            return true;
    }
    return false;
}

function validate(def, candidate, strict) {
    if (!def || typeof def !== "object")
        return { valid: false };

    switch (def.type) {
    case "bool":
        return typeof candidate === "boolean"
            ? { valid: true, value: candidate }
            : { valid: false };

    case "int": {
        if (typeof candidate !== "number" || !Number.isFinite(candidate))
            return { valid: false };
        if (strict && !Number.isInteger(candidate))
            return { valid: false };
        let value = Math.round(candidate);
        if (typeof def.minimum === "number")
            value = Math.max(def.minimum, value);
        if (typeof def.maximum === "number")
            value = Math.min(def.maximum, value);
        return { valid: true, value: value };
    }

    case "real": {
        if (typeof candidate !== "number" || !Number.isFinite(candidate))
            return { valid: false };
        let value = candidate;
        if (typeof def.minimum === "number")
            value = Math.max(def.minimum, value);
        if (typeof def.maximum === "number")
            value = Math.min(def.maximum, value);
        return { valid: true, value: value };
    }

    case "string":
        return typeof candidate === "string"
            ? { valid: true, value: candidate }
            : { valid: false };

    case "enum":
        return validEnum(def, candidate)
            ? { valid: true, value: candidate }
            : { valid: false };

    case "list": {
        if (!Array.isArray(candidate))
            return { valid: false };
        const itemDef = def.items || { type: "string" };
        const result = [];
        for (let i = 0; i < candidate.length; ++i) {
            const item = validate(itemDef, candidate[i], strict);
            if (!item.valid) {
                if (strict)
                    return { valid: false };
                continue;
            }
            result.push(item.value);
        }
        return { valid: true, value: result };
    }

    case "map": {
        if (!isPlainObject(candidate))
            return { valid: false };
        const valueDef = def.values || { type: "string" };
        const result = {};
        for (const key of Object.keys(candidate)) {
            if (key === "__proto__" || key === "constructor" || key === "prototype")
                continue;
            const item = validate(valueDef, candidate[key], strict);
            if (!item.valid) {
                if (strict)
                    return { valid: false };
                continue;
            }
            result[key] = item.value;
        }
        return { valid: true, value: result };
    }

    case "object": {
        if (!isPlainObject(candidate))
            return { valid: false };
        const properties = def.properties || {};
        const result = {};
        for (const key of Object.keys(properties)) {
            const propDef = properties[key];
            if (Object.prototype.hasOwnProperty.call(candidate, key)) {
                const prop = validate(propDef, candidate[key], strict);
                if (!prop.valid) {
                    if (strict)
                        return { valid: false };
                    result[key] = clone(propDef.default);
                    continue;
                }
                result[key] = prop.value;
            } else if (propDef.default !== undefined) {
                result[key] = clone(propDef.default);
            }
        }
        return { valid: true, value: result };
    }

    default:
        return { valid: false };
    }
}

function defaultValue(def) {
    return def && def.default !== undefined ? clone(def.default) : undefined;
}

function labels(def) {
    return def && def.label ? def.label : "";
}

function description(def) {
    return def && def.description ? def.description : "";
}

function options(def) {
    return def && Array.isArray(def.options) ? def.options : [];
}
