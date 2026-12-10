// Pure geometry and interaction rules for the wallpaper card hand. Keeping
// them free of Qt types lets the panel stay declarative and makes the reload
// and gesture edge cases testable with qmltestrunner.

function normalizeCount(value) {
    const count = Number(value);
    return Number.isFinite(count) && count > 0 ? Math.floor(count) : 0;
}

function modelCount(model) {
    if (!model)
        return 0;
    return normalizeCount(model.count !== undefined ? model.count : model.length);
}

function modelValue(model, index) {
    if (!model)
        return "";
    return typeof model.get === "function"
        ? model.get(index, "fileUrl") : model[index];
}

// Clamps a card rank to the model. A missing/empty model has no valid rank.
function clampIndex(index, count) {
    const total = normalizeCount(count);
    if (total === 0)
        return -1;

    const value = Number(index);
    if (!Number.isFinite(value))
        return 0;
    return Math.max(0, Math.min(total - 1, Math.round(value)));
}

// Content offset that puts index under the middle of the view.
function contentXForIndex(index, stride, margin) {
    const step = Number(stride);
    if (!Number.isFinite(step) || step <= 0)
        return 0;

    const value = Number(index);
    const offset = Number.isFinite(value) ? value : 0;
    const edge = Number(margin);
    return offset * step - (Number.isFinite(edge) ? edge : 0);
}

// Nearest card rank for a raw content offset.
function indexForContentX(position, stride, margin, count) {
    const total = normalizeCount(count);
    if (total === 0)
        return -1;

    const step = Number(stride);
    if (!Number.isFinite(step) || step <= 0)
        return 0;

    const offset = Number(position);
    if (!Number.isFinite(offset))
        return 0;

    const edge = Number(margin);
    const raw = (offset + (Number.isFinite(edge) ? edge : 0)) / step;
    if (!Number.isFinite(raw))
        return 0;
    return Math.max(0, Math.min(total - 1, Math.round(raw)));
}

// First rank whose fileUrl matches. Empty keys never match, so a blank focus
// falls back to the applied wallpaper instead of selecting an arbitrary card.
function indexOfFile(model, fileUrl) {
    const key = String(fileUrl ?? "");
    const total = modelCount(model);
    if (key.length === 0 || total === 0)
        return -1;

    for (let index = 0; index < total; ++index) {
        if (String(modelValue(model, index) ?? "") === key)
            return index;
    }
    return -1;
}

// The card to centre after a model reload: keep the file the user was looking
// at even when its rank changed (wallpaper inserted/removed before it), else
// fall back to the applied wallpaper.
function resolveFocusIndex(model, focusedFile, selectedIndex) {
    const total = modelCount(model);
    if (total === 0)
        return -1;

    let target = indexOfFile(model, focusedFile);
    if (target < 0) {
        const selected = Number(selectedIndex);
        target = Number.isFinite(selected) && selected >= 0 ? Math.round(selected) : 0;
    }
    return Math.max(0, Math.min(total - 1, target));
}

function stepIndex(index, delta, count) {
    const total = normalizeCount(count);
    if (total === 0)
        return -1;

    const current = clampIndex(index, total);
    const change = Number(delta);
    const step = Number.isFinite(change) ? Math.trunc(change) : 0;
    return Math.max(0, Math.min(total - 1, current + step));
}

// Where a drag should land. A swipe shorter than half a slot still advances
// one card in the dragged direction, so a small flick never springs back;
// longer drags settle to the nearest card.
function resolveDropIndex(startIndex, position, stride, margin, count) {
    const total = normalizeCount(count);
    if (total === 0)
        return -1;

    const start = clampIndex(startIndex, total);
    const step = Number(stride);
    if (!Number.isFinite(step) || step <= 0)
        return start;

    const moved = Number(position) - contentXForIndex(start, step, margin);
    if (!Number.isFinite(moved))
        return start;

    if (Math.abs(moved) >= step / 2)
        return indexForContentX(position, step, margin, total);
    if (Math.abs(moved) > 1)
        return stepIndex(start, moved > 0 ? 1 : -1, total);
    return start;
}

// How strongly a card is lifted, as a smooth function of its distance from the
// middle. Full size at the centre, fully resting by 0.7 slots, with no kink at
// either end so scrolling never produces a visible size pop.
function selectionStrength(distance) {
    const value = Number(distance);
    if (!Number.isFinite(value))
        return 0;

    const closeness = Math.max(0, Math.min(1, 1 - Math.abs(value) / 0.7));
    return closeness * closeness * (3 - 2 * closeness);
}

// True when a pointer went down and up without turning into a scroll.
function isTap(pressX, pressY, releaseX, releaseY, threshold) {
    const dx = Number(releaseX) - Number(pressX);
    const dy = Number(releaseY) - Number(pressY);
    const limit = Number(threshold);
    if (!Number.isFinite(dx) || !Number.isFinite(dy)
            || !Number.isFinite(limit) || limit < 0)
        return false;
    return dx * dx + dy * dy <= limit * limit;
}
