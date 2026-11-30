.pragma library

// The scan waves' clock: while discovering, a soap bubble leaves the core
// every EVERY seconds, grows past the outer belt in LIFE seconds and each
// device its equator reaches answers with an echo. Every value is a plain
// function of the scene's effects clock (fxTime) and of when the scan started
// and stopped, so nothing runs on its own: a hidden view stays frozen and a
// stop lets the waves in flight finish their trip.
// Sizes are in ring radii (the inner ring's horizontal radius, rx * innerNorm).

var EVERY = 1.3;   // s between two waves; lane 2's Scan chip beats on it
var LIFE = 2.6;    // s from the core's edge to REACH (two waves in flight at most)
var REACH = 1.85;  // where a wave ends: it wraps the outer belt (r = 1 is 1.79 ring radii)
var STILL = 1.1;   // Reduce motion: the one still sphere, a little past the ring
var ECHO = 2.4;    // 1/s: how fast a device's echo fades
var TAIL = 1.5;    // s an echo lasts at most

// Where a wave is born: the core's edge, in ring radii
function start(coreSize, ringRx) {
    return ringRx > 0 ? coreSize / 2 / ringRx : 0;
}

// The last wave born by t: waves are born at from + k * EVERY, before the
// stop (until; Infinity while scanning). -1 when none was.
function lastK(t, from, until) {
    if (t < from)
        return -1;
    return Math.min(Math.floor((t - from) / EVERY), Math.ceil((until - from) / EVERY) - 1);
}

// The age (0..1 of LIFE) of the wave in flight with k % 2 === parity, -1 when
// none is: LIFE is two EVERY, so each parity has one wave in flight at most
function wave(t, from, until, parity) {
    let k = lastK(t, from, until);
    if (k >= 0 && k % 2 !== parity)
        k--;
    if (k < 0)
        return -1;
    const u = (t - from - k * EVERY) / LIFE;
    return u < 1 ? u : -1;
}

// How far a wave of age u has grown, 0..1: fast out of the core, slow at the end
function grow(u) {
    return 1 - (1 - u) * (1 - u);
}

// Its radius in ring radii, from s0 (the core's edge) to REACH
function scale(u, s0) {
    return s0 + (REACH - s0) * grow(u);
}

// Its opacity: a quick fade in at the core, then it thins out as it grows.
// Half strength at most: the scan is a background hint, not the focus
function alpha(u) {
    return u < 0 ? 0 : 0.35 * Math.pow(1 - u, 1.2) * Math.min(1, u / 0.06);
}

// When a wave born at `born` reaches a device n ring radii away (-1: never)
function hitAt(born, n, s0) {
    if (n < s0 || n > REACH)
        return -1;
    return born + (1 - Math.sqrt(1 - (n - s0) / (REACH - s0))) * LIFE;
}

// A device's echo at t, 0..1: it flashes when a wave's equator reaches it
// and fades in TAIL seconds; the brightest of the waves still echoing
function echo(t, from, until, n, s0) {
    let fl = 0;
    for (let k = lastK(t, from, until); k >= 0; k--) {
        const th = hitAt(from + k * EVERY, n, s0);
        if (th < 0 || t - th >= TAIL)
            break;
        if (t >= th)
            fl = Math.max(fl, Math.exp(-ECHO * (t - th)));
    }
    return fl;
}

// The birth time of the last wave that reached a device n ring radii away by
// t, -1 when none has: one ping per wave keys on it
function lastHit(t, from, until, n, s0) {
    for (let k = lastK(t, from, until); k >= 0; k--) {
        const born = from + k * EVERY;
        const th = hitAt(born, n, s0);
        if (th < 0)
            return -1;
        if (th <= t)
            return born;
    }
    return -1;
}

// The inner ring's glow, 0..1: up in a quarter second once the scan starts,
// down as fast once it stops
function glow(t, from, until) {
    if (t < from)
        return 0;
    const up = 1 - Math.exp(-4 * (t - from));
    return t < until ? up : up * Math.exp(-4 * (t - until));
}

// Whether a wave or an echo is still showing: while scanning, then until the
// last wave has reached REACH and its last echo has faded
function busy(t, from, until) {
    if (t < from)
        return false;
    if (t < until)
        return true;
    const k = lastK(t, from, until);
    return k >= 0 && t < from + k * EVERY + LIFE + TAIL;
}
