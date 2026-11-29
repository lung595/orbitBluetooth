// Bluetooth turned off and on: which one-shot plays, how long, how far it is,
// and what each part of the scene shows along it and at rest.
// Run from the plugin root: gjs tests/onOff.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const O = load("OnOff.js", ["IMPLODE_MS", "BANG_MS", "OFF_STARS", "BURST", "POINT", "SPIRAL_TURN", "SPIRAL_PULL"]);
const r = v => Math.round(v * 1000) / 1000;

eq("off implodes, on bangs", [O.phaseFor(false, true, true), O.phaseFor(true, true, true)], ["implode", "bang"]);
eq("Reduce motion snaps, both ways", [O.phaseFor(false, false, true), O.phaseFor(true, false, true)], ["", ""]);
eq("nobody sees the scene: it snaps", [O.phaseFor(false, true, false), O.phaseFor(true, true, false)], ["", ""]);
eq("the implosion is 1.3 s, the big bang 1.5 s", [O.durationOf("implode"), O.durationOf("bang"), O.durationOf("")], [1300, 1500, 0]);
eq("progress: 0 at the start, half way, done, never beyond", [O.progress(10, 10, 1300), O.progress(10.75, 10, 1500), O.progress(11.3, 10, 1300), O.progress(20, 10, 1300)], [0, 0.5, 1, 1]);
eq("progress: a clock behind the start reads 0", O.progress(9, 10, 1300), 0);
eq("progress: no one-shot is always done", O.progress(10, 10, 0), 1);

// At rest (no phase), each curve is the on or the off look, whatever t says
eq("at rest on: full stars, core whole and warm, no flash, no ghosts",
   [O.stars("", 0.3, true), O.coreScale("", 0.3), O.cold("", 0.3, true), O.flash("", 0.3), O.flashScale("", 0.3), O.ghosts("", 0.3, true)], [1, 1, 0, 0, 1, 0]);
eq("at rest off: stars at 55 %, the core whole and grey, the ghosts shown",
   [O.stars("", 0.3, false), O.coreScale("", 0.3), O.cold("", 0.3, false), O.flash("", 0.3), O.ghosts("", 0.3, false)], [0.55, 1, 1, 0, 1]);

// Implosion: from the on look to the off look
eq("implosion starts on the on look", [O.stars("implode", 0, false), O.coreScale("implode", 0), O.cold("implode", 0, false), O.ghosts("implode", 0, false)], [1, 1, 0, 0]);
eq("half way the core has swelled and the stars dim", [r(O.coreScale("implode", 0.5)), O.stars("implode", 0.5, false) < 1 && O.stars("implode", 0.5, false) > 0.55], [1.1, true]);
eq("the core becomes a point once the devices are in", [r(O.coreScale("implode", 0.86)), r(O.coreScale("implode", 0.9))], [0.04, 0.04]);
eq("a faint glint as it does, nothing at the end", [O.flash("implode", 0.85), O.flash("implode", 1)], [0.35, 0]);
eq("implosion ends on the off look", [O.stars("implode", 1, false), O.coreScale("implode", 1), O.cold("implode", 1, false), O.ghosts("implode", 1, false)], [0.55, 1, 1, 1]);
eq("the ghosts come only once the core is cold", [O.ghosts("implode", 0.8, false), O.cold("implode", 0.88, false)], [0, 1]);

// Big bang: from the off look to the on look
eq("the bang starts on the off look", [O.stars("bang", 0, true), O.coreScale("bang", 0), O.cold("bang", 0, true), O.flash("bang", 0), O.ghosts("bang", 0, true)], [0.55, 1, 1, 0, 1]);
eq("the core gathers itself, then bursts", [r(O.coreScale("bang", 0.18)), r(O.coreScale("bang", 0.3))], [0.75, 1.15]);
eq("the flash peaks at the burst and spreads", [O.flash("bang", 0.24), r(O.flashScale("bang", 0.7))], [1, 3.5]);
eq("half way: the ghosts are gone, the core is warm, the flash fades", [O.ghosts("bang", 0.5, true), O.cold("bang", 0.5, true), O.flash("bang", 0.5) > 0 && O.flash("bang", 0.5) < 1], [0, 0, true]);
eq("the bang ends on the on look", [O.stars("bang", 1, true), r(O.coreScale("bang", 1)), O.cold("bang", 1, true), O.flash("bang", 1), O.ghosts("bang", 1, true)], [1, 1, 0, 0, 0]);

// The devices falling in
eq("a device is whole at the start and gone once swallowed", [O.shrink(0, 0.5), O.shrink(0.72, 1), O.shrink(1, 0)], [1, 0, 0]);
eq("each at its own moment: a low hash goes first", O.shrink(0.45, 0) < O.shrink(0.45, 1), true);
eq("all of them before the core shrinks", [0, 0.3, 0.7, 1].map(hash => O.shrink(0.72, hash)), [0, 0, 0, 0]);
eq("the name goes first", [O.nameFade(0), O.nameFade(0.125), O.nameFade(0.25), O.nameFade(1)], [1, 0.5, 0, 0]);
eq("thrown out, the name comes once the body is off the core", [O.nameRise(0), O.nameRise(O.BURST), r(O.nameRise(0.4)), O.nameRise(0.5), O.nameRise(1)], [0, 0, 0.5, 1, 1]);

// The spiral: nearer each step and turned, on the orbit's tilt
const rx = 200, ry = 60;
const p = O.spiral(150, 0, rx, ry);
eq("the target is nearer the core, on the orbit's ellipse", r(Math.hypot(p.x / rx, p.y / ry)), r(0.75 * 0.7));
eq("...and turned the way the orbit goes (down on the screen from the right)", [p.x > 0, p.y > 0], [true, true]);
let x = 150, y = 0;
for (let i = 0; i < 10; i++) {
    const q = O.spiral(x, y, rx, ry);
    x = q.x;
    y = q.y;
}
eq("followed again and again it winds into the core", Math.hypot(x / rx, y / ry) < 0.03, true);

done();
