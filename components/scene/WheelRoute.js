.pragma library

// Where a wheel gesture over the scene goes (SkyZoom): it zooms the sky, or
// it passes to what lies under the pointer (a volume: the gauge, a group
// member, the card). The first event of a gesture decides, and the gesture
// keeps that target until it pauses, so a zoom that drifts over a planet
// never moves its volume, and a volume turn that slips off it never zooms.

// A pause this long (ms) ends a gesture
var PAUSE_MS = 300;
// The zoom's range and its step per notch
var MIN = 0.8;
var MAX = 1.5;
var STEP = 1.1;

// One wheel event: `s` is the gesture so far (null at first), `taken` whether
// something under the pointer takes the wheel, `dy` the vertical angle delta.
// Returns the new state: its target ("zoom" or "pass") and, for a zoom, the
// whole notches turned (touchpads send small deltas, added up as NotchWheel
// does) with the rest kept for the next event.
function route(s, now, taken, dy) {
    const fresh = !s || now - s.at > PAUSE_MS;
    const target = fresh ? (taken ? "pass" : "zoom") : s.target;
    const sum = target === "zoom" ? (fresh ? 0 : s.sum) + dy : 0;
    const notches = Math.trunc(sum / 120);
    return {
        "target": target,
        "at": now,
        "sum": sum - notches * 120,
        "notches": notches
    };
}

function zoomStep(zoom, notches) {
    return Math.min(MAX, Math.max(MIN, zoom * Math.pow(STEP, notches)));
}
