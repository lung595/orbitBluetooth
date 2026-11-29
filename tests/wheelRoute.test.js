// The wheel over the scene: zoom on the sky, or pass to a volume, decided by a
// gesture's first event and held until a 300 ms pause (WheelRoute.js).
// Run from the plugin root: gjs tests/wheelRoute.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const W = load("WheelRoute.js");

// A gesture as a list of [time, taken, dy]: the targets and the notches turned
function play(events) {
    let s = null;
    return events.map(([t, taken, dy]) => (s = W.route(s, t, taken, dy)).target + ":" + s.notches);
}

eq("the first event decides: the sky zooms, a volume passes", [play([[0, false, 120]]), play([[0, true, 120]])], [["zoom:1"], ["pass:0"]]);
eq("held through events under 300 ms apart, then free after a pause", play([[0, true, 120], [250, false, 120], [500, false, 120], [801, false, 120]]), ["pass:0", "pass:0", "pass:0", "zoom:1"]);
eq("a volume gesture never zooms, even when it drifts onto the sky", play([[0, true, 120], [100, false, 120], [200, false, -240]]), ["pass:0", "pass:0", "pass:0"]);
eq("a zoom keeps zooming over a planet", play([[0, false, 120], [100, true, 120], [200, true, -120]]), ["zoom:1", "zoom:1", "zoom:-1"]);
eq("touchpad deltas add up to a notch", play([[0, false, 50], [20, false, 50], [40, false, 50], [60, false, -30]]), ["zoom:0", "zoom:0", "zoom:1", "zoom:0"]);
eq("a pause drops the half notch left over", play([[0, false, 100], [400, false, 30]]), ["zoom:0", "zoom:0"]);
eq("zoom steps by 1.1 per notch", [W.zoomStep(1, 1), W.zoomStep(1.1, -1)], [1.1, 1]);
eq("zoom clamps at 0.8 and 1.5", [W.zoomStep(1, -10), W.zoomStep(1, 10), W.zoomStep(1.45, 1)], [0.8, 1.5, 1.5]);

done();
