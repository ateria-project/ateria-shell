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

// Index in the current model of the card to focus after deleting the card at
// index. The next card takes its place; deleting the last card falls back to
// the previous card. Deleting the only card leaves no card to focus.
function replacementIndexAfterDelete(index, count) {
    const total = normalizeCount(count);
    if (total <= 1)
        return -1;

    const removed = clampIndex(index, total);
    return removed < total - 1 ? removed + 1 : removed - 1;
}

// Horizontal offset of a card from the middle of the fan. Spacing is widest
// at the centre and shrinks linearly with distance, with a floor so the
// outermost cards still separate: near cards get room to breathe, far cards
// stack into a tighter deck. The result is the integral of that spacing, so
// the curve is continuous and monotonic instead of snapping between bands.
function fanOffset(slots, centerSpacing, falloff, minimumSpacing) {
    const value = Number(slots);
    const spacing = Number(centerSpacing);
    if (!Number.isFinite(value) || value === 0
            || !Number.isFinite(spacing) || spacing <= 0)
        return 0;

    const shrink = Number(falloff);
    const rate = Number.isFinite(shrink) && shrink > 0 ? shrink : 0;
    const floor = Number(minimumSpacing);
    const minimum = Number.isFinite(floor) ? Math.max(0, Math.min(1, floor)) : 0;

    const distance = Math.abs(value);
    let travelled = distance;
    if (rate > 0) {
        const turn = Math.max(0, (1 - minimum) / rate);
        if (distance <= turn)
            travelled = distance - rate * distance * distance / 2;
        else
            travelled = turn - rate * turn * turn / 2
                + minimum * (distance - turn);
    }
    return Math.sign(value) * spacing * travelled;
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

// Delay before a card joins the wave, in normalised transition progress. The
// square root makes the first neighbour wait noticeably while later cards join
// with shorter and shorter gaps, so the hand starts slow and then accelerates
// instead of doling every card out at the same rhythm.
function staggerDelay(distance, step, maxDelay) {
    const value = Number(distance);
    const spacing = Number(step);
    const cap = Number(maxDelay);
    if (!Number.isFinite(value) || value <= 0
            || !Number.isFinite(spacing) || spacing <= 0)
        return 0;

    const wait = spacing * Math.sqrt(value);
    return Number.isFinite(cap) && cap >= 0 ? Math.min(cap, wait) : wait;
}

// Normalised position of a card inside its stagger window. Zero before the
// delay, one after the window ends.
function staggerWindow(progress, delay, span) {
    const value = Number(progress);
    const start = Number(delay);
    const duration = Number(span);
    if (!Number.isFinite(value) || !Number.isFinite(start)
            || !Number.isFinite(duration) || duration <= 0)
        return 0;

    return Math.max(0, Math.min(1, (value - start) / duration));
}

// Snappy entrance curve: the card leaves the bottom edge at speed and settles
// softly into its slot. `spring` adds a small ease-out-back overshoot, used
// only on the card in the middle; neighbours land without a bounce.
function staggerEnter(progress, delay, span, spring) {
    const t = staggerWindow(progress, delay, span);
    const requested = Number(spring);
    const back = Number.isFinite(requested) ? Math.max(0, requested) : 0;
    const remaining = t - 1;
    return 1 + (back + 1) * remaining * remaining * remaining
        + back * remaining * remaining;
}

// Window length for one card's rise. Farther cards animate for longer than
// the centred one, so the slide up slows down toward the edges of the hand.
// `remaining` is the progress left before the master clock ends; the window is
// capped by it so every card still lands inside its slot.
function staggerSpan(distance, base, step, remaining) {
    const d = Math.abs(Number(distance));
    const b = Number(base);
    if (!Number.isFinite(d) || !Number.isFinite(b) || b <= 0)
        return 0;

    const grow = Number(step);
    const span = b + (Number.isFinite(grow) && grow > 0 ? grow * d : 0);
    const left = Number(remaining);
    if (Number.isFinite(left) && left >= 0)
        return Math.min(left, span);
    return span;
}

// Soft ease-out used when the hand retracts: quick at first, gentle at the
// bottom edge, with no overshoot on the way out.
function staggerIn(progress, delay, span) {
    const t = staggerWindow(progress, delay, span);
    return 1 - Math.pow(1 - t, 3);
}

// Push the scroll target by one input delta, keeping it inside the hand's
// travel. The target is where the hand is headed; it can sit ahead of the hand
// while the wheel is still being turned, so fast input adds up instead of
// being clamped to one card per event.
function pushScrollTarget(target, delta, min, max) {
    const current = Number(target);
    const push = Number(delta);
    if (!Number.isFinite(current) || !Number.isFinite(push))
        return 0;

    let next = current + push;
    const low = Number(min);
    const high = Number(max);
    if (Number.isFinite(low) && Number.isFinite(high) && low <= high)
        next = Math.max(low, Math.min(high, next));
    return next;
}

// Frame-rate independent exponential follow. The hand covers the same fraction
// of the remaining gap per time constant regardless of frame rate, so a light
// nudge moves a little, while a hard spin leaves a long gap and moves fast.
function approachScroll(position, target, dt, responseTime) {
    const current = Number(position);
    const destination = Number(target);
    const step = Number(dt);
    const tau = Number(responseTime);
    if (!Number.isFinite(current) || !Number.isFinite(destination))
        return 0;
    if (!Number.isFinite(step) || step <= 0
            || !Number.isFinite(tau) || tau <= 0)
        return current;

    return current + (destination - current) * (1 - Math.exp(-step / tau));
}

// Convert one wheel event into pixels of hand travel. An angle delta is a
// discrete mouse notch (120 units per notch) and maps to a fixed part of a
// card; a pixel delta is continuous trackpad travel and moves the hand almost
// one-to-one. Angle wins when both are present because compositors often
// attach a tiny pixel delta to a real notch. Positive means "advance".
function wheelScrollDelta(angleDelta, pixelDelta, anglePerNotch, notchPixels,
        pixelGain) {
    const angle = Number(angleDelta);
    const perNotch = Number(anglePerNotch);
    const notch = Number(notchPixels);
    if (Number.isFinite(angle) && angle !== 0) {
        if (!Number.isFinite(perNotch) || perNotch <= 0
                || !Number.isFinite(notch))
            return 0;
        return -angle / perNotch * notch;
    }

    const pixels = Number(pixelDelta);
    const gain = Number(pixelGain);
    if (!Number.isFinite(pixels) || pixels === 0
            || !Number.isFinite(gain) || gain <= 0)
        return 0;
    return -pixels * gain;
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
