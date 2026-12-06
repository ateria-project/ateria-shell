.pragma library

// Horizontal anchor math for bar-triggered surfaces. Kept in plain JS so the
// clamping behavior can be tested without constructing QML windows.
function anchoredX(anchorX, panelWidth, screenWidth, margin, fallbackX) {
    const width = Number(screenWidth) || 0;
    const panel = Number(panelWidth) || 0;
    const inset = Number(margin) || 0;

    if (width <= 0)
        return inset;

    const fallback = (fallbackX === undefined || fallbackX === null)
        ? (width - panel) / 2
        : Number(fallbackX);
    const anchor = Number(anchorX);
    if (!isFinite(anchor) || anchor < 0)
        return fallback;

    const minX = inset;
    const maxX = Math.max(inset, width - panel - inset);
    return Math.max(minX, Math.min(maxX, anchor - panel / 2));
}
