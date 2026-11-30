// The first-use tips (Coach.js): the bubbles' order, a tip seen never comes back, nothing while busy, the arrow's path.
// Run from the plugin root: gjs tests/coach.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const Coach = load("Coach.js");

const calm = { "awake": true, "btOn": true };
const busy = [{ "dragging": true }, { "cardOpen": true }, { "menuOpen": true }, { "helpOpen": true }, { "awake": false }, { "btOn": false }];

// The bubbles come in order, once each
eq("first launch: drag to the center", Coach.bubble(0, calm), Coach.CENTER);
eq("then the ring", Coach.bubble(Coach.CENTER, calm), Coach.RING);
eq("then the black hole", Coach.bubble(Coach.CENTER | Coach.RING, calm), Coach.HOLE);
eq("all seen: none again", Coach.bubble(Coach.CENTER | Coach.RING | Coach.HOLE, calm), 0);
eq("a bubble seen out of order is not shown again", Coach.bubble(Coach.RING, calm), Coach.CENTER);
eq("nor after the first", Coach.bubble(Coach.CENTER | Coach.HOLE, calm), Coach.RING);
busy.forEach(b => eq("no bubble while " + Object.keys(b)[0] + " is " + Object.values(b)[0], Coach.bubble(0, Object.assign({}, calm, b)), 0));

// The arrow: animated once, then a ghost after a still hover, never over a bubble
const bubblesSeen = Coach.CENTER | Coach.RING | Coach.HOLE;
const over = Object.assign({ "pointed": true }, calm);
eq("no arrow while a bubble waits", Coach.hint(0, over), null);
eq("first time over a device: the animated arrow to the center", Coach.hint(bubblesSeen, over), { "bit": Coach.CONNECT, "out": false, "animated": true });
eq("over a connected one: outward", Coach.hint(bubblesSeen, Object.assign({ "pointedConnected": true }, over)), { "bit": Coach.DISCONNECT, "out": true, "animated": true });
eq("seen: nothing while the pointer moves", Coach.hint(bubblesSeen | Coach.CONNECT, over), null);
eq("seen: the ghost once it stood still", Coach.hint(bubblesSeen | Coach.CONNECT, Object.assign({ "still": true }, over)), { "bit": Coach.CONNECT, "out": false, "animated": false });
eq("no device pointed, no arrow", Coach.hint(bubblesSeen, calm), null);
busy.forEach(b => eq("no arrow while " + Object.keys(b)[0] + " is " + Object.values(b)[0], Coach.hint(bubblesSeen, Object.assign({ "still": true }, over, b)), null));

// Its path: in, from edge to edge; out, from the far edge
eq("in: from the body's edge to the core's", Coach.arrow({ "px": 100, "py": 0 }, 10, 0, 0, 20, false, 30), { "x": 90, "y": 0, "angle": 180, "length": 70 });
eq("out: from the far edge, away from the core", Coach.arrow({ "px": 100, "py": 0 }, 10, 0, 0, 20, true, 30), { "x": 110, "y": 0, "angle": 0, "length": 30 });
eq("a body on the core does not divide by zero", Number.isFinite(Coach.arrow({ "px": 0, "py": 0 }, 10, 0, 0, 20, false, 30).x), true);

done();
