.pragma library
.import "../centre/Gauge.js" as Gauge
.import "../volume/Polar.js" as Polar

// The connected ring turned like a radio knob to switch Bluetooth (RingKnob).
// The knob's value is in degrees round the dial, clockwise from the top: 0 is
// ON (the top), 180 is OFF (the bottom). A turn starts from where Bluetooth is
// and moves by how far the pointer goes round, so the ring can be grabbed
// anywhere; only the far end arms it. The ring is an ellipse (the orbit seen in
// perspective), so the pointer is read in the ellipse's own frame, where the
// ring is the unit circle. Pure functions, tested by tests/knob.test.js.

var OFF = 180;
var STEP = 30;          // degrees between two detents: 7 from ON to OFF
var MAX_MOVE = 40;      // most one pointer move may turn it: a pointer that cuts across the middle does not jump
var ARM = 2;            // degrees short of the far end that still count as there
var BAND = 22;          // px either side of the ring where a press grabs it: a 44 px wide target, as a finger needs
// Gauge.turn counts from its arc's start (bottom left): the top is 135 degrees on
var TOP_TURN = 135;

function clamp(v) {
    return Math.max(0, Math.min(OFF, v));
}

// The pointer in the ring's frame, where the ring is the unit circle.
// `geo` is the ellipse OrbitWorld draws: {cx, cy, rx, ry}
function norm(geo, x, y) {
    return { "nx": (x - geo.cx) / geo.rx, "ny": (y - geo.cy) / geo.ry };
}

// Where the pointer is round the dial: top 0, right 90, bottom 180, left 270
function dialAt(geo, x, y) {
    const p = norm(geo, x, y);
    return ((Gauge.turn(0, 0, p.nx, p.ny) - TOP_TURN) % 360 + 360) % 360;
}

// Whether a pointer is on the ring: within `band` px of it (measured along the
// line from the centre), all the way round. Only the radial half of Gauge.hit:
// its gap is at the bottom, where OFF sits
function onBand(geo, x, y, band) {
    const p = norm(geo, x, y);
    const r = Math.hypot(p.nx, p.ny);
    if (r === 0)
        return false;
    const phi = Math.atan2(p.ny, p.nx);
    return Math.abs(r - 1) * Math.hypot(geo.rx * Math.cos(phi), geo.ry * Math.sin(phi)) <= band;
}

// Where the knob rests: at ON while Bluetooth is on, at OFF while it is off
function rest(on) {
    return on ? 0 : OFF;
}

function capped(d) {
    return Math.max(-MAX_MOVE, Math.min(MAX_MOVE, d));
}

// The knob after the pointer went from dial angle `last` to `now`: the shorter
// way round (359 to 1 is 2 degrees on), at most MAX_MOVE, kept between ON and OFF
function step(value, last, now) {
    return clamp(value + capped(((now - last + 540) % 360) - 180));
}

// The knob after a two-finger twist of `delta` degrees (clockwise positive, as
// QML's rotation): the same way as a drag round the ring
function twist(value, delta) {
    return clamp(value + capped(delta));
}

// The detent the knob is at: 0 (ON) to 6 (OFF)
function detent(value) {
    return Math.round(clamp(value) / STEP);
}

// Turned to the far end from where Bluetooth is: letting go switches it
function armed(value, on) {
    return on ? value >= OFF - ARM : value <= ARM;
}

// The point of the ring `deg` degrees round the dial (Polar.point counts from
// 3 o'clock, clockwise: the top is -90 there)
function pointAt(geo, deg) {
    const p = Polar.point(0, 0, 1, deg - 90);
    return { "x": geo.cx + p.x * geo.rx, "y": geo.cy + p.y * geo.ry };
}
function detentPoint(geo, k) {
    return pointAt(geo, k * STEP);
}

// How bright the ring is: full at ON, pale at OFF (Bluetooth off), so it pales
// as it is turned off and wakes as it is turned back on
function warmth(value) {
    return 1 - 0.7 * clamp(value) / OFF;
}
