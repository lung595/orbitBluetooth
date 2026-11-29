// Bluetooth turned off and on: which one-shot plays, how long, how far it is.
// Run from the plugin root: gjs tests/onOff.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const O = load("OnOff.js", ["IMPLODE_MS", "BANG_MS"]);

eq("off implodes, on bangs", [O.phaseFor(false, true, true), O.phaseFor(true, true, true)], ["implode", "bang"]);
eq("Reduce motion snaps, both ways", [O.phaseFor(false, false, true), O.phaseFor(true, false, true)], ["", ""]);
eq("nobody sees the scene: it snaps", [O.phaseFor(false, true, false), O.phaseFor(true, true, false)], ["", ""]);
eq("the implosion is 1.3 s, the big bang 1.5 s", [O.durationOf("implode"), O.durationOf("bang"), O.durationOf("")], [1300, 1500, 0]);
eq("progress: 0 at the start, half way, done, never beyond", [O.progress(10, 10, 1300), O.progress(10.75, 10, 1500), O.progress(11.3, 10, 1300), O.progress(20, 10, 1300)], [0, 0.5, 1, 1]);
eq("progress: a clock behind the start reads 0", O.progress(9, 10, 1300), 0);
eq("progress: no one-shot is always done", O.progress(10, 10, 0), 1);

done();
