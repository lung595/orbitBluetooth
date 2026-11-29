// What a screen reader says for a device and for the black hole (Spoken.js).
// Run from the plugin root: gjs tests/spoken.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const S = load("Spoken.js");

eq("a connected device: name, state, battery", S.device("WH-1000XM6", true, true, 72, false), "WH-1000XM6, connected, 72 %");
eq("charging is said after the level", S.device("Buds", true, true, 40, true), "Buds, connected, 40 %, charging");
eq("no battery known: no level", S.device("Mouse", false, true, -1, false), "Mouse, not connected");
eq("a stranger is not paired", S.device("Speaker", false, false, -1, false), "Speaker, not paired");
eq("0 % is still a level", S.device("Pad", true, true, 0, false), "Pad, connected, 0 %");
eq("the black hole counts what it holds", [S.hidden(0), S.hidden(1), S.hidden(3)], ["Hidden, none", "Hidden, 1 device", "Hidden, 3 devices"]);

done();
