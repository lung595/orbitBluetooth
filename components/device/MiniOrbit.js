.pragma library
.import "../scene/Physics.js" as Physics
.import "../centre/Perspective.js" as Perspective

// The bar pill's mini-orbit: the connected devices' glyphs on a small ellipse
// around the Bluetooth icon, seen from the profile view's camera (15 degrees,
// Perspective.FLAT), still at rest. A change (a device in or out, Bluetooth
// off) is a move of every glyph from where it is to where it goes, eased over
// SPAN; the pill's own short-lived timer reads `at()` until it is over.
// Pure, tested by tests/miniOrbit.test.js.

var MAX = 3;                    // glyphs on the orbit, like the old stack
var SPAN = 2000;                // ms a move lasts; then nothing runs
var TURN = Math.PI * 2 / 3;     // what the orbit turns when a device connects
var EDGE = 1.35;                // radius, of the orbit's, of the pill's edge: where a glyph enters and leaves
var RX = 0.95;                  // orbit's half width, of the icon's size
var GLYPH = 0.6;                // a glyph on the orbit's nearest point, of the icon's size

function ease(t) {
    return 1 - Math.pow(1 - Math.max(0, Math.min(1, t)), 3);
}

// An angle brought into (-PI, PI], so a glyph takes the short way round
function wrap(a) {
    const w = a - Math.ceil((a - Math.PI) / (2 * Math.PI)) * 2 * Math.PI;
    return w <= -Math.PI ? w + 2 * Math.PI : w;
}

// Where glyph `p` is, a share `e` (eased) of the way through its move: its
// angle, its radius (1 on the orbit, EDGE at the pill's edge, 0 sunk into the
// icon) and its opacity
function at(p, e) {
    return {
        "a": Perspective.lerp(p.a0, p.a1, e),
        "r": Perspective.lerp(p.r0, p.r1, e),
        "o": Perspective.lerp(p.o0, p.o1, e)
    };
}

// The orbit's turn at rest for `n` glyphs, the nearest to `phase` that keeps
// them off the icon: the ellipse is so flat that a glyph at its near or far
// point covers the icon or hides behind it. One or two sit on the sides,
// three a twelfth of a turn or more off those points.
function rest(phase, n) {
    const step = n % 2 ? Math.PI / n : 2 * Math.PI / n;
    return n ? Math.round(phase / step) * step : phase;
}

// The glyphs' moves after a change. `glyphs` are the moves under way, seen a
// share `e` of the way, `keys` the devices to show now, in order, `phase` the
// orbit's turn at rest and `on` whether Bluetooth is. A glyph keeps where it
// was going: the orbit settles on the turn that moves those staying the least
// from their targets, so a change in the middle of a move finishes it, and
// turns a third more when one comes in (riding the turn in from the edge),
// then on to the nearest rest() (half a turn when the second comes in).
// One that goes slides out to the edge, or into the icon when Bluetooth is off.
function plan(glyphs, e, keys, phase, on) {
    const now = glyphs.map(p => Object.assign({ "key": p.key, "gone": p.gone, "to": p.a1 }, at(p, e)));
    const n = keys.length;
    const slot = i => i / Math.max(1, n) * 2 * Math.PI;
    let s = 0, c = 0;
    keys.forEach((k, i) => {
        const p = now.find(q => q.key === k && !q.gone);
        if (p) {
            s += Math.sin(p.to - slot(i));
            c += Math.cos(p.to - slot(i));
        }
    });
    const base = Math.hypot(s, c) > 1e-6 ? Math.atan2(s, c) : phase;
    const next = rest(base + (keys.some(k => !now.some(q => q.key === k && !q.gone)) ? TURN : 0), n);
    const moves = keys.map((k, i) => {
        const to = next + slot(i);
        const from = now.find(q => q.key === k) ?? { "a": to - TURN, "r": EDGE, "o": 0 };
        return { "key": k, "gone": false, "a0": from.a, "r0": from.r, "o0": from.o, "a1": from.a + wrap(to - from.a), "r1": 1, "o1": 1 };
    });
    for (const p of now)
        if (keys.indexOf(p.key) < 0)
            moves.push({ "key": p.key, "gone": true, "a0": p.a, "r0": p.r, "o0": p.o, "a1": p.a, "r1": on ? EDGE : 0, "o1": 0 });
    return { "glyphs": moves, "phase": next };
}

// A glyph at angle `a` and radius `r` on the orbit of a pill of icon size
// `icon` centred on (cx, cy): its place, depth (-1 far .. 1 near), size and
// how much of its colour it keeps
function place(cx, cy, icon, a, r) {
    const rx = icon * RX * r;
    const s = Physics.ringSlot({ "cx": cx, "ringCy": cy, "rx": rx, "innerNorm": 1, "ringRy": rx * Perspective.FLAT }, 0, 1, a);
    return {
        "x": s.x,
        "y": s.y,
        "depth": s.depth,
        "size": icon * GLYPH * Perspective.size(s.depth, 1) * Math.min(1, r),
        "haze": Perspective.haze(s.depth, 1)
    };
}
