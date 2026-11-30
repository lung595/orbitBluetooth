// One scan ping per wave across the shell's views (components/scene/ScanPing.js).
// Run from the plugin root: gjs tests/scanPing.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const P = load("ScanPing.js");
const W = load("ScanWave.js");
const every = W.EVERY * 1000;

eq("the gap sits under a wave's period", P.GAP_MS < every && P.GAP_MS > every / 2, true);
// One view: every wave rings
eq("one view: each wave rings", [0, 1, 2, 3].map(k => P.due(10000 + k * every)), [true, true, true, true]);
// Two views 0.3 s out of step: the second never adds a ping
const heard = [];
for (let k = 0; k < 4; k++)
    for (const at of [20000 + k * every, 20300 + k * every])
        if (P.due(at))
            heard.push(at);
eq("two views out of step: one ping per wave", heard, [20000, 20000 + every, 20000 + 2 * every, 20000 + 3 * every]);
// Two views 1.1 s apart: after one early ping they settle on one per wave
const late = [];
for (let k = 0; k < 4; k++)
    for (const at of [40000 + k * every, 41100 + k * every])
        if (P.due(at))
            late.push(at - 40000);
eq("two views far apart: one ping per wave once settled", late, [0, 1100, 1100 + every, 1100 + 2 * every, 1100 + 3 * every]);

done();
