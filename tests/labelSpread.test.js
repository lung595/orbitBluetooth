// The devices' names spread so that none covers another (LabelSpread.js): a crowd, the scene's edges, the hysteresis, the other names.
// Run from the plugin root: gjs tests/labelSpread.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const L = load("LabelSpread.js");
const bounds = { "x": 0, "y": 0, "w": 460, "h": 300 };

// A label under a device at (cx, cy), 60 x 24, 20 px from its centre
function box(key, cx, cy) {
    return { "key": key, "x": cx - 30, "y": cy + 20, "w": 60, "h": 24, "alt": cy - 20 - 24 };
}
function placed(boxes, out) {
    return out.map((o, i) => {
        const b = boxes[i];
        return { "x": b.x + o.dx, "y": (o.flip ? b.alt : b.y) + o.dy, "w": b.w, "h": b.h };
    });
}
function anyOverlap(rects) {
    for (let i = 0; i < rects.length; i++)
        for (let j = i + 1; j < rects.length; j++)
            if (L.overlap(rects[i], rects[j], 0) > 0)
                return true;
    return false;
}

// --- A crowd --------------------------------------------------------------------------
// Eight devices close together on the near arc of the ring, 34 px apart
const crowd = [];
for (let i = 0; i < 8; i++)
    crowd.push(box("d" + i, 110 + i * 34, 200 + Math.sin(i / 7 * Math.PI) * 14));
const out = L.spread(crowd, [], bounds, {});
const rects = placed(crowd, out);
eq("a crowd: the eight names cover none of the others", anyOverlap(rects), false);
eq("a crowd: the first name keeps its own place", [out[0].dx, out[0].dy, out[0].flip], [0, 0, false]);
eq("the edges: no name leaves the scene", rects.every(r => r.x >= 0 && r.y >= 0 && r.x + r.w <= bounds.w && r.y + r.h <= bounds.h), true);
eq("the edges: a name past the side is brought back in", (() => {
    const o = L.spread([box("e", 10, 100)], [], bounds, {})[0];
    return [o.dx, o.flip];
})(), [20, false]);

// --- Nothing to do ---------------------------------------------------------------------
const apart = [box("a", 60, 60), box("b", 300, 60), box("c", 200, 220)];
eq("names apart are not moved", L.spread(apart, [], bounds, {}).map(o => [o.dx, o.dy, o.flip]), [[0, 0, false], [0, 0, false], [0, 0, false]]);
eq("the same input gives the same spread", JSON.stringify(L.spread(crowd, [], bounds, {})), JSON.stringify(out));

// --- Hysteresis ------------------------------------------------------------------------
// Two names: the second one went to the other side. Its neighbour moves 3 px
// away, so its own place would just about be free: it stays where it is.
const pair = [box("a", 200, 100), box("b", 230, 100)];
const first = L.spread(pair, [], bounds, {});
const last = { "a": first[0].place, "b": first[1].place };
eq("two names: the second one goes elsewhere", first[1].place !== 0, true);
eq("hysteresis: a label keeps its place while its own is only just free", L.spread([box("a", 200, 100), box("b", 262, 100)], [], bounds, last)[1].place, first[1].place);
eq("hysteresis: it goes back home once there is room", L.spread([box("a", 200, 100), box("b", 300, 100)], [], bounds, last)[1].place, 0);
eq("hysteresis: pushed far out, it comes back to the nearest place with room", L.spread([box("a", 200, 100), box("b", 250, 100)], [], bounds, { "a": 0, "b": L.PLACES.length - 1 })[1].place, L.spread([box("a", 200, 100), box("b", 250, 100)], [], bounds, {})[1].place);
eq("hysteresis: it keeps its own place with a touch of overlap (up to 4 px)", L.spread([box("a", 200, 100), box("b", 258, 100)], [], bounds, { "a": 0, "b": 0 })[1].place, 0);
eq("hysteresis: more than that and it moves", L.spread([box("a", 200, 100), box("b", 250, 100)], [], bounds, { "a": 0, "b": 0 })[1].place !== 0, true);

// --- The other names -------------------------------------------------------------------
// The host's name under the core, the black hole's name in a corner
const host = { "x": 180, "y": 150, "w": 100, "h": 18 };
const hole = { "x": 360, "y": 250, "w": 70, "h": 16 };
const near = [box("h", 230, 125), box("k", 395, 225)];
const moved = placed(near, L.spread(near, [host, hole], bounds, {}));
eq("the host's and the black hole's names are kept clear", moved.map(r => [L.overlap(r, host, 0), L.overlap(r, hole, 0)]), [[0, 0], [0, 0]]);

done();
