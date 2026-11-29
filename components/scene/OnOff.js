.pragma library

// Bluetooth turned off and on, as numbers: how long the implosion (off) and the
// big bang (on) last and how far one is. The scene plays them as one-shots on
// its one effects clock (OrbitOnOff). Pure functions, tested by
// tests/onOff.test.js.

const IMPLODE_MS = 1300;
const BANG_MS = 1500;

function clamp01(v) {
    return Math.max(0, Math.min(1, v));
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
