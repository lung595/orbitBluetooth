.pragma library

// The long press, as numbers: how long a press must stay put to count as a right
// click, how far the pointer may wander meanwhile, and when its ring is drawn;
// and the longer hold of the host core, which switches Bluetooth (CoreHold).
// Pure functions, tested by tests/hold.test.js.

// A press held this long (ms) acts as a right click (D368)
const HOLD_MS = 500;
// The pointer's drift (px) past which the press is a drag, not a hold: the same
// threshold the pointers use to pick a device up
const SLOP = 5;
// A click is over before this (ms): the ring is not drawn for it, so a plain click shows nothing
const RING_AFTER_MS = 120;
// The core is held a full second to switch Bluetooth: long enough that nobody
// does it by accident, a click is over before CLICK_MS, and a hold let go in
// between drains its arc back in DRAIN_MS and does nothing
const CORE_MS = 1000;
const CLICK_MS = 300;
const DRAIN_MS = 260;

function clamp01(v) {
    return Math.max(0, Math.min(1, v));
}

// How much of the hold is done, 0..1, after `elapsed` ms
function progress(elapsed) {
    return clamp01(elapsed / HOLD_MS);
}

// A hold `ms` long (the long press's by default) is done
function done(elapsed, ms) {
    return elapsed >= (ms || HOLD_MS);
}

function ringVisible(elapsed) {
    return elapsed >= RING_AFTER_MS;
}

// The core's arc, 0..1: it starts once the press is no click any more, so a
// click never shows it, and it is full when the hold is done
function coreArc(elapsed) {
    return clamp01((elapsed - CLICK_MS) / (CORE_MS - CLICK_MS));
}

// Has the pointer moved far enough from where it was pressed to be a drag?
function moved(from, to) {
    return Math.hypot(to.x - from.x, to.y - from.y) > SLOP;
}
