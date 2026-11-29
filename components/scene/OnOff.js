.pragma library

// Bluetooth turned off and on, as numbers: how long the implosion (off) and the
// big bang (on) last, and what each part of the scene shows at a point `t` of
// them (0 = start, 1 = done). The scene plays them as one-shots on its one
// effects clock (OrbitOnOff), every part binds its own curve here, and between
// two of them each curve rests at its value for on or off. Pure functions,
// tested by tests/onOff.test.js.

const IMPLODE_MS = 1300;
const BANG_MS = 1500;
// The stars while Bluetooth is off: the sky dims, it never goes black
const OFF_STARS = 0.55;
// When the big bang bursts: the core has gathered itself, the light goes out
// and the devices are thrown back to their places
const BURST = 0.18;
// The host core at its smallest, when the last device is in: a point of light
const POINT = 0.04;
// An imploding device chases a point this far round and this much nearer the
// core, from wherever it is: the spring turns that into a spiral that winds in
// before the device is swallowed
const SPIRAL_TURN = 40;
const SPIRAL_PULL = 0.7;

function clamp01(v) {
    return Math.max(0, Math.min(1, v));
}
// Where t is between a and b, 0..1
function seg(t, a, b) {
    return clamp01((t - a) / (b - a));
}
function smooth(x) {
    return x * x * (3 - 2 * x);
}
function easeOut(x) {
    return 1 - Math.pow(1 - x, 3);
}

// Which one-shot an adapter change plays: none with Reduce motion or when
// nobody sees the scene (it snaps to its new state)
function phaseFor(on, motion, seen) {
    if (!motion || !seen)
        return "";
    return on ? "bang" : "implode";
}
function durationOf(phase) {
    return phase === "bang" ? BANG_MS : phase === "implode" ? IMPLODE_MS : 0;
}
// How far a one-shot started at `at` is at `now` (both in seconds of the effects clock)
function progress(now, at, ms) {
    return ms > 0 ? clamp01((now - at) * 1000 / ms) : 1;
}

// The starfield's opacity: it dims as the devices fall in, and comes back with the bang
function stars(phase, t, on) {
    if (phase === "implode")
        return 1 - (1 - OFF_STARS) * smooth(seg(t, 0.2, 1));
    if (phase === "bang")
        return OFF_STARS + (1 - OFF_STARS) * easeOut(seg(t, 0.15, 0.6));
    return on ? 1 : OFF_STARS;
}
// The host core's size. Implosion: it swells a little as it swallows the
// devices, shrinks to a point once the last one is in, and comes back as the
// cold core. Big bang: it gathers itself, bursts, then settles.
function coreScale(phase, t) {
    if (phase === "implode") {
        const big = 1 + 0.1 * smooth(seg(t, 0, 0.5));
        return big + (POINT - big) * smooth(seg(t, 0.72, 0.85)) + (1 - POINT) * easeOut(seg(t, 0.9, 1));
    }
    if (phase === "bang")
        return 1 - 0.25 * smooth(seg(t, 0, BURST)) + 0.4 * easeOut(seg(t, BURST, 0.3)) - 0.15 * smooth(seg(t, 0.3, 0.7));
    return 1;
}
// How cold the core is, 0 (Bluetooth's accent) .. 1 (grey): it greys as it
// shrinks, and warms back as it bursts
function cold(phase, t, on) {
    if (phase === "implode")
        return smooth(seg(t, 0.7, 0.88));
    if (phase === "bang")
        return 1 - smooth(seg(t, 0.1, 0.35));
    return on ? 0 : 1;
}
// The light out of the core: the bang's burst, a faint glint as the core becomes a point
function flash(phase, t) {
    if (phase === "bang")
        return easeOut(seg(t, BURST, 0.24)) * (1 - smooth(seg(t, 0.24, 0.7)));
    if (phase === "implode")
        return 0.35 * seg(t, 0.8, 0.85) * (1 - seg(t, 0.85, 0.95));
    return 0;
}
// How far the bang's light has spread, as a scale of the glow
function flashScale(phase, t) {
    return phase === "bang" ? 1 + 2.5 * easeOut(seg(t, BURST, 0.7)) : 1;
}
// The dashed ghosts of the known devices, shown while Bluetooth is off
function ghosts(phase, t, on) {
    if (phase === "implode")
        return smooth(seg(t, 0.85, 1));
    if (phase === "bang")
        return 1 - smooth(seg(t, 0, 0.2));
    return on ? 0 : 1;
}
// An imploding device's size: each one is swallowed at its own moment (its
// hash, 0..1), all of them before the core shrinks
function shrink(t, hash) {
    const end = 0.5 + 0.22 * hash;
    return 1 - Math.pow(seg(t, end - 0.4, end), 3);
}
// An imploding device's name goes first
function nameFade(t) {
    return 1 - seg(t, 0, 0.25);
}
// A device thrown out by the big bang shows its name once it has left the
// core, so the names do not pile up on the host's
function nameRise(t) {
    return smooth(seg(t, 0.3, 0.5));
}
// The point an imploding device chases, as an offset from the core, from its
// own offset (dx, dy): turned and pulled in on the orbit's ellipse (rx, ry), so
// the spiral keeps the orbit's tilt
function spiral(dx, dy, rx, ry) {
    const a = SPIRAL_TURN * Math.PI / 180;
    const nx = dx / rx, ny = dy / ry;
    return {
        "x": (nx * Math.cos(a) - ny * Math.sin(a)) * SPIRAL_PULL * rx,
        "y": (nx * Math.sin(a) + ny * Math.cos(a)) * SPIRAL_PULL * ry
    };
}
