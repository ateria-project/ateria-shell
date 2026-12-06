.pragma library

// Estimate the current playback position from a sparse MPRIS anchor. Keeping
// this pure lets the shell test the timing rules without a live player.
function estimate(anchor, anchorTimestamp, nowMs, playing, length) {
    let value = Math.max(0, Number(anchor) || 0);
    const timestamp = Number(anchorTimestamp) || 0;
    const now = Number(nowMs);
    if (playing && timestamp > 0 && Number.isFinite(now))
        value += Math.max(0, now - timestamp) / 1000;

    const duration = Math.max(0, Number(length) || 0);
    return duration > 0 ? Math.min(duration, value) : value;
}
