.pragma library

// Pure cell-space layout for the home screen widget grid.
//
// Widgets are plain objects: { id, type, screen, x, y, w, h, config }.
// `x`/`y` is the top-left cell and `w`/`h` the span in cells. Every function
// leaves its inputs untouched and returns a new list, or null when an edit
// cannot be placed. Widgets may overlap: the grid only bounds them, and list
// order is the stacking order (later entries draw on top). Each screen has an
// independent grid.

function toInt(value, fallback) {
    const number = Number(value);
    return Number.isFinite(number) ? Math.round(number) : fallback;
}

function positiveInt(value, fallback) {
    const number = toInt(value, fallback);
    return number > 0 ? number : fallback;
}

function rectOf(widget) {
    return {
        x: toInt(widget?.x, 0),
        y: toInt(widget?.y, 0),
        w: positiveInt(widget?.w, 1),
        h: positiveInt(widget?.h, 1)
    };
}

// Fits a candidate rect inside the grid without changing its size beyond
// what the grid can hold.
function normalizeRect(value, columns, rows) {
    if (!value || typeof value !== "object")
        return null;
    const maxColumns = positiveInt(columns, 1);
    const maxRows = positiveInt(rows, 1);
    const w = Math.max(1, Math.min(maxColumns, positiveInt(value.w, 1)));
    const h = Math.max(1, Math.min(maxRows, positiveInt(value.h, 1)));
    return {
        x: Math.max(0, Math.min(maxColumns - w, toInt(value.x, 0))),
        y: Math.max(0, Math.min(maxRows - h, toInt(value.y, 0))),
        w: w,
        h: h
    };
}

function cloneWidget(widget) {
    const config = {};
    const source = widget?.config;
    if (source && typeof source === "object") {
        for (const key of Object.keys(source)) {
            const value = source[key];
            if (value !== null && value !== undefined)
                config[key] = String(value);
        }
    }

    return {
        id: String(widget?.id ?? ""),
        type: String(widget?.type ?? ""),
        screen: String(widget?.screen ?? ""),
        x: toInt(widget?.x, 0),
        y: toInt(widget?.y, 0),
        w: positiveInt(widget?.w, 1),
        h: positiveInt(widget?.h, 1),
        config: config
    };
}

// Half-open cell rectangles: touching edges do not overlap.
function overlaps(left, right) {
    return left.x < right.x + right.w && right.x < left.x + left.w
        && left.y < right.y + right.h && right.y < left.y + left.h;
}

function onScreen(widget, screen) {
    return String(widget?.screen ?? "") === String(screen ?? "");
}

function indexOfWidget(list, id) {
    const widgets = list ?? [];
    for (let index = 0; index < widgets.length; ++index) {
        if (String(widgets[index].id) === String(id))
            return index;
    }
    return -1;
}

// Where a widget would land if dropped at `target`, without committing.
function previewPlacement(list, id, target, columns, rows) {
    const index = indexOfWidget(list, id);
    if (index < 0)
        return null;

    const widget = list[index];
    const size = rectOf(widget);
    return normalizeRect({ x: target?.x, y: target?.y, w: size.w, h: size.h }, columns, rows);
}

function placeWidget(list, id, target, columns, rows) {
    const placement = previewPlacement(list, id, target, columns, rows);
    if (!placement)
        return null;

    const index = indexOfWidget(list, id);
    const next = list.slice();
    next[index] = Object.assign(cloneWidget(list[index]), placement);
    return next;
}

function addWidget(list, widget, columns, rows) {
    const candidate = cloneWidget(widget);
    if (candidate.id.length === 0 || candidate.type.length === 0)
        return null;
    if (indexOfWidget(list, candidate.id) >= 0)
        return null;

    const clamped = normalizeRect(rectOf(candidate), columns, rows);
    if (!clamped)
        return null;

    return (list ?? []).concat([Object.assign(candidate, clamped)]);
}

function resizeWidget(list, id, size, columns, rows, minSize, maxSize) {
    const index = indexOfWidget(list, id);
    if (index < 0)
        return null;

    const widget = list[index];
    const maxColumns = positiveInt(columns, 1);
    const maxRows = positiveInt(rows, 1);
    const minimumW = positiveInt(minSize?.w, 1);
    const minimumH = positiveInt(minSize?.h, 1);
    const maximumW = Math.min(maxColumns, positiveInt(maxSize?.w, maxColumns));
    const maximumH = Math.min(maxRows, positiveInt(maxSize?.h, maxRows));

    const w = Math.max(minimumW, Math.min(maximumW, toInt(size?.w, widget.w)));
    const h = Math.max(minimumH, Math.min(maximumH, toInt(size?.h, widget.h)));
    // Growing near an edge shifts the widget back inside instead of clipping.
    const candidate = {
        x: Math.min(toInt(widget.x, 0), maxColumns - w),
        y: Math.min(toInt(widget.y, 0), maxRows - h),
        w: w,
        h: h
    };

    const next = list.slice();
    next[index] = Object.assign(cloneWidget(widget), candidate);
    return next;
}

function removeWidget(list, id) {
    return (list ?? []).filter(widget => String(widget.id) !== String(id));
}

// Moves a widget to the end of the list, which is the top of the stack.
function raiseWidget(list, id) {
    const widgets = list ?? [];
    const index = indexOfWidget(widgets, id);
    if (index < 0)
        return null;

    const next = widgets.slice();
    next.push(next.splice(index, 1)[0]);
    return next;
}

// Clamps every widget into the grid after a resolution change. Order is
// preserved because it is the stacking order; overlaps are left alone.
function normalize(list, columns, rows) {
    const maxColumns = positiveInt(columns, 1);
    const maxRows = positiveInt(rows, 1);
    const result = [];
    for (const widget of list ?? []) {
        const clamped = normalizeRect(rectOf(widget), maxColumns, maxRows);
        if (!clamped)
            continue;
        result.push(Object.assign(cloneWidget(widget), clamped));
    }
    return result;
}

function forScreen(list, screen) {
    return (list ?? []).filter(widget => onScreen(widget, screen)).map(widget => cloneWidget(widget));
}

// Topmost widget containing the given cell point, or null. Widgets may
// overlap, so the list is scanned back to front: later entries draw on top.
// `preferredId` wins when it contains the point, for a widget the view raises
// above the stack while it is selected.
function widgetAt(list, x, y, preferredId) {
    const px = toInt(x, -1);
    const py = toInt(y, -1);
    if (px < 0 || py < 0)
        return null;

    const widgets = list ?? [];
    const contains = widget => {
        const rect = rectOf(widget);
        return px >= rect.x && px < rect.x + rect.w
            && py >= rect.y && py < rect.y + rect.h;
    };

    const preferred = String(preferredId ?? "");
    if (preferred.length > 0) {
        for (const widget of widgets) {
            if (String(widget.id) === preferred && contains(widget))
                return widget;
        }
    }

    for (let index = widgets.length - 1; index >= 0; --index) {
        if (contains(widgets[index]))
            return widgets[index];
    }
    return null;
}

// Drops malformed entries, duplicate ids and widgets without a type.
function sanitize(list) {
    const seen = {};
    const result = [];
    for (const item of Array.isArray(list) ? list : []) {
        if (!item || typeof item !== "object")
            continue;
        const widget = cloneWidget(item);
        if (widget.id.length === 0 || widget.type.length === 0 || seen[widget.id])
            continue;
        seen[widget.id] = true;
        result.push(widget);
    }
    return result;
}

// Stable text form for change detection and tests: order-independent.
function canonical(list) {
    const widgets = (list ?? []).slice().sort((left, right) =>
        String(left.id).localeCompare(String(right.id)));
    return JSON.stringify(widgets.map(widget => {
        const config = widget.config ?? {};
        const pairs = Object.keys(config).sort().map(key => [key, String(config[key])]);
        return [
            String(widget.id),
            String(widget.type),
            String(widget.screen),
            toInt(widget.x, 0),
            toInt(widget.y, 0),
            positiveInt(widget.w, 1),
            positiveInt(widget.h, 1),
            pairs
        ];
    }));
}

function layoutsEqual(left, right) {
    return canonical(left) === canonical(right);
}
