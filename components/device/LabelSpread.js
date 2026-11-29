.pragma library

// Spreads the devices' names so that none covers another, nor the host's name
// or the black hole's: a label keeps its own place when it is free, else takes
// the nearest free one (the other side of its device, half a line further out,
// half a label sideways), and it never leaves the scene. Pure, tested by
// tests/labelSpread.test.js; OrbitPhysics runs it on each step the scene moves,
// for two dozen labels at most (each one is checked against those before it).

// px: a label leaves its place only past this much overlap, and goes back to a
// nearer one (its own first) only with this much room; without the band it
// would flicker between two places as the orbit turns
var STICKY = 4;
// px kept between two labels, so that they do not touch
var GAP = 2;

// The places a label may take, nearest first: [other side, half lines out, half widths sideways]
var PLACES = (function () {
    const all = [];
    for (let out = 0; out <= 4; out++)
        for (const flip of [false, true])
            for (const side of [0, -1, 1])
                all.push([flip, out, side]);
    const cost = p => (p[0] ? 1 : 0) + p[1] * 1.5 + Math.abs(p[2]) * 2;
    return all.map((p, i) => [p, i]).sort((a, b) => cost(a[0]) - cost(b[0]) || a[1] - b[1]).map(e => e[0]);
})();

// How far two boxes go into each other (px, the shorter way out), 0 when apart
function overlap(a, b, pad) {
    const ox = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x) + pad;
    const oy = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y) + pad;
    return ox > 0 && oy > 0 ? Math.min(ox, oy) : 0;
}

function _clamp(v, lo, hi) {
    return Math.max(lo, Math.min(v, hi));
}

// The box at place `i`, kept inside the bounds, and the top of its side
function _at(box, i, bounds) {
    const [flip, out, side] = PLACES[i];
    const top = flip ? box.alt : box.y;
    // Out is away from the device: up on the upper side
    const up = flip ? box.alt < box.y : box.y < box.alt;
    const x = _clamp(box.x + side * box.w / 2, bounds.x, Math.max(bounds.x, bounds.x + bounds.w - box.w));
    const y = _clamp(top + (up ? -1 : 1) * out * box.h / 2, bounds.y, Math.max(bounds.y, bounds.y + bounds.h - box.h));
    return { "i": i, "top": top, "r": { "x": x, "y": y, "w": box.w, "h": box.h } };
}

function _score(r, placed, pad) {
    let s = 0;
    for (const p of placed)
        s += overlap(r, p, pad);
    return s;
}

// `boxes`: the shown labels, most important first, as { key, x, y, w, h, alt }
// (y the top on its own side of the device, alt the top on the other side);
// `obstacles`: the other names, as { x, y, w, h }; `bounds`: the scene; `last`:
// the place each key took the step before ({ key: index in PLACES }).
// Returns, in the order of `boxes`, { key, dx, dy, flip, place }: flip sends
// the label to the other side, dx and dy move it from the top of that side.
function spread(boxes, obstacles, bounds, last) {
    const placed = (obstacles || []).slice();
    const before = last || {};
    return (boxes || []).map(box => {
        const was = before[box.key];
        let pick = null;
        if (was >= 0 && was < PLACES.length) {
            // A nearer place with room to spare wins, home first; else it stays
            for (let i = 0; i < was && !pick; i++) {
                const c = _at(box, i, bounds);
                if (_score(c.r, placed, GAP + STICKY) === 0)
                    pick = c;
            }
            if (!pick) {
                const kept = _at(box, was, bounds);
                if (_score(kept.r, placed, GAP) <= STICKY)
                    pick = kept;
            }
        }
        if (!pick) {
            let best = Infinity;
            for (let i = 0; i < PLACES.length && best > 0; i++) {
                const c = _at(box, i, bounds);
                const s = _score(c.r, placed, GAP);
                if (s < best) {
                    best = s;
                    pick = c;
                }
            }
        }
        placed.push(pick.r);
        return { "key": box.key, "dx": pick.r.x - box.x, "dy": pick.r.y - pick.top, "flip": PLACES[pick.i][0], "place": pick.i };
    });
}
