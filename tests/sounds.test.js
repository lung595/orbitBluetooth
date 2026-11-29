// The UI sounds are wired end to end: every name the code plays is in
// SoundFx's map, every sound in the map has its wav in sounds/, and every wav
// is made by scripts/gen_sounds.py (a missing one is silent, with no error).
// Run from the plugin root: gjs tests/sounds.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { eq, done, read, list } = imports.lib;

const fx = read("components/common/SoundFx.qml");
const mapped = [...fx.matchAll(/^\s+"(\w+)": (\w+),?$/gm)].map(m => m[1]);
const wavs = [...fx.matchAll(/sounds\/(\w+\.wav)/g)].map(m => m[1]);
const made = [...read("scripts/gen_sounds.py").matchAll(/^write\("(\w+\.wav)"/gm)].map(m => m[1]);

// Every name played anywhere in the components
const played = new Set();
for (const dir of list("components"))
    for (const f of list("components/" + dir, ".qml"))
        for (const m of read("components/" + dir + "/" + f).matchAll(/sounds\.play\("(\w+)"\)/g))
            played.add(m[1]);

eq("the map has the five sounds", mapped, ["connect", "disconnect", "snap", "error", "ping"]);
eq("every sound played is in the map", [...played].filter(n => !mapped.includes(n)), []);
eq("the scan's ping is played", played.has("ping"), true);
eq("every sound in the map has its wav in sounds/", wavs.filter(w => !list("sounds", ".wav").includes(w)), []);
eq("every wav is made by gen_sounds.py", list("sounds", ".wav").filter(w => !made.includes(w)), []);

done();
