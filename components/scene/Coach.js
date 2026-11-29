.pragma library

// The first-use tips as pure rules: the three bubbles of a first launch
// (drag a device to the center, turn the ring, the black hole), shown once
// each and in order, and the arrow over a pointed device (to the center to
// connect, outward to disconnect), animated the first time, then only as a
// still ghost once the pointer has rested STILL_MS on it. What was seen is a
// mask of the bits below, kept by Prefs.seeTips. Tested by tests/coach.test.js.

var CENTER = 1;
var RING = 2;
var HOLE = 4;
var CONNECT = 8;
var DISCONNECT = 16;
var BUBBLES = [CENTER, RING, HOLE];
var STILL_MS = 2000;

// Nothing is taught while nobody looks, with Bluetooth off, or while the
// user is busy: a drag, a card, a menu or the keys' legend
function calm(f) {
    return !!f.awake && !!f.btOn && !f.dragging && !f.cardOpen && !f.menuOpen && !f.helpOpen;
}

// The first-launch bubble to show (CENTER, RING or HOLE), or 0
function bubble(seen, f) {
    if (!calm(f))
        return 0;
    for (var i = 0; i < BUBBLES.length; i++)
        if (!(seen & BUBBLES[i]))
            return BUBBLES[i];
    return 0;
}

// The arrow over the pointed device, { bit, out, animated }, or null. Out
// (pull away to disconnect) for a connected device, in (drag to the center)
// for another. Never over a bubble still to be read.
function hint(seen, f) {
    if (!calm(f) || !f.pointed || bubble(seen, f))
        return null;
    var out = !!f.pointedConnected;
    var bit = out ? DISCONNECT : CONNECT;
    if (!(seen & bit))
        return { "bit": bit, "out": out, "animated": true };
    return f.still ? { "bit": bit, "out": out, "animated": false } : null;
}

// Where the arrow runs, { x, y, angle (degrees), length }: in, from the
// body's edge to the core's; out, from the body's far edge, `reach` long
function arrow(b, bR, cx, cy, coreR, out, reach) {
    var dx = cx - b.px, dy = cy - b.py;
    var d = Math.hypot(dx, dy) || 1;
    var ux = dx / d, uy = dy / d;
    if (out)
        return { "x": b.px - ux * bR, "y": b.py - uy * bR, "angle": Math.atan2(-uy, -ux) * 180 / Math.PI, "length": reach };
    return { "x": b.px + ux * bR, "y": b.py + uy * bR, "angle": Math.atan2(uy, ux) * 180 / Math.PI, "length": Math.max(0, d - bR - coreR) };
}
