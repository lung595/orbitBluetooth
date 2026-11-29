// The scan waves' clock (ScanWave.js): births every EVERY seconds, the two
// waves in flight, how they grow and fade, the devices' echoes, the ring's
// glow and how long the waves run on after a stop.
// Run from the plugin root: gjs tests/scanWave.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const W = load("ScanWave.js");
const near = (a, b) => Math.abs(a - b) < 1e-9;
const from = 10, s0 = 0.25;

// --- births -----------------------------------------------------------------------------
eq("lastK: none before the start, the first at it, one more every EVERY", [W.lastK(9.9, from, Infinity), W.lastK(from, from, Infinity), W.lastK(from + W.EVERY * 3.5, from, Infinity)], [-1, 0, 3]);
eq("lastK: none is born at or after the stop", [W.lastK(30, from, from + W.EVERY * 2), W.lastK(30, from, from + W.EVERY * 2 + 0.01), W.lastK(30, from, from)], [1, 2, -1]);
eq("lastK: never scanned", W.lastK(0, -10, -10), -1);

// --- the two waves in flight ---------------------------------------------------------------
const t1 = from + W.EVERY * 1.5;
eq("wave: at 1.5 EVERY, wave 0 is three quarters out and wave 1 a quarter", [near(W.wave(t1, from, Infinity, 0), 0.75), near(W.wave(t1, from, Infinity, 1), 0.25)], [true, true]);
eq("wave: a parity with no wave yet is -1", W.wave(from + 0.5, from, Infinity, 1), -1);
eq("wave: each parity has one wave in flight at most (LIFE is two EVERY)", W.LIFE, 2 * W.EVERY);
let ages = [];
for (let t = from + W.EVERY; t < from + 20; t += 0.07)
    ages.push(W.wave(t, from, Infinity, 0), W.wave(t, from, Infinity, 1));
eq("wave: while scanning (once both started), both are in flight, ages in 0..1", ages.every(u => u >= 0 && u < 1), true);
const stop = from + W.EVERY * 4 + 0.3;
eq("wave: after a stop the waves in flight finish, then none", [W.wave(stop + 1, from, stop, 0) > 0, W.wave(stop + 1, from, stop, 1) > 0, W.wave(stop + W.LIFE, from, stop, 0), W.wave(stop + W.LIFE, from, stop, 1)], [true, true, -1, -1]);

// --- growth and fade --------------------------------------------------------------------
eq("scale: from the core's edge to REACH, never back", [W.scale(0, s0), near(W.scale(1, s0), W.REACH), W.scale(0.5, s0) > W.scale(0.4, s0)], [s0, true, true]);
eq("scale: fast out of the core, slow at the end", W.scale(0.5, s0) - s0 > (W.REACH - s0) / 2, true);
eq("alpha: 0 at birth and at the end, highest just out of the core", [W.alpha(0), near(W.alpha(1), 0), W.alpha(0.06) > W.alpha(0.03), W.alpha(0.06) > W.alpha(0.5), W.alpha(-1)], [0, true, true, true, 0]);
eq("start: the core's edge in ring radii", [W.start(80, 160), W.start(80, 0)], [0.25, 0]);
eq("REACH wraps the outer belt: r = 1 is 1 / innerNorm (0.56) ring radii, plus its float", W.REACH > 1 / 0.56 + 0.03, true);
eq("STILL sits a little past the ring", W.STILL > 1 && W.STILL < 1.25, true);

// --- echoes ------------------------------------------------------------------------------
const n = 1.6, hit = W.hitAt(from, n, s0);
eq("hitAt: the wave reaches a device where its scale is n", near(W.scale((hit - from) / W.LIFE, s0), n), true);
eq("hitAt: never inside the core or past REACH", [W.hitAt(from, 0.1, s0), W.hitAt(from, W.REACH + 0.01, s0)], [-1, -1]);
eq("echo: dark before the first wave reaches it, full at the hit, fading", [W.echo(hit - 0.01, from, Infinity, n, s0), near(W.echo(hit, from, Infinity, n, s0), 1), W.echo(hit + 0.5, from, Infinity, n, s0) < 0.5], [0, true, true]);
eq("echo: each wave lights it again", near(W.echo(hit + W.EVERY, from, Infinity, n, s0), 1), true);
eq("echo: none past REACH or inside the core", [W.echo(hit, from, Infinity, 2, s0), W.echo(from + 0.5, from, Infinity, 0.1, s0)], [0, 0]);
eq("echo: the last wave's echo plays after a stop, then dark", [W.echo(W.hitAt(from + W.EVERY * 4, n, s0), from, stop, n, s0) > 0.99, W.echo(stop + W.LIFE + W.TAIL, from, stop, n, s0)], [true, 0]);

// --- one ping per wave ---------------------------------------------------------------------
eq("lastHit: none before the first hit, then the birth of the wave that hit", [W.lastHit(hit - 0.01, from, Infinity, n, s0), W.lastHit(hit, from, Infinity, n, s0), W.lastHit(hit + W.EVERY - 0.01, from, Infinity, n, s0), W.lastHit(hit + W.EVERY, from, Infinity, n, s0)], [-1, from, from, from + W.EVERY]);
eq("lastHit: a device out of reach never hits", W.lastHit(from + 30, from, Infinity, 2, s0), -1);
const born = new Set();
for (let t = from; t < stop + 5; t += 1 / 30)
    born.add(W.lastHit(t, from, stop, n, s0));
eq("lastHit: once per wave born before the stop (5 waves), plus none", born.size, 5 + 1);

// --- the ring's glow and the busy span -----------------------------------------------------
eq("glow: off before, up in a quarter second, down after the stop", [W.glow(from - 1, from, Infinity), W.glow(from + 0.75, from, Infinity) > 0.9, W.glow(stop + 0.75, from, stop) < 0.1], [0, true, true]);
eq("busy: while scanning, then until the last echo faded", [W.busy(from - 1, from, Infinity), W.busy(from + 100, from, Infinity), W.busy(stop + 1, from, stop), W.busy(from + W.EVERY * 4 + W.LIFE + W.TAIL, from, stop)], [false, true, true, false]);
eq("busy: never scanned", W.busy(0, -10, -10), false);

done();
