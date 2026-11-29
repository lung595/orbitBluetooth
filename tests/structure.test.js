// The split by role of the two big types: OrbitState (base of OrbitScene) and
// BodyState (base of DeviceBody) hold the state and never read one of the
// parts (the rule in their headers), so a reader follows any state property
// in that one file.
// Run from the plugin root: gjs tests/structure.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { eq, done, read, list } = imports.lib;

// Code only: comments may name the parts to explain the rule
const code = src => src.split("\n").map(l => l.replace(/\/\/.*$/, "")).join("\n");

// A base type never reads the parts its derived type names (ids, aliases and
// the extra names given), and no property is declared in both files
function split(derivedPath, basePath, extra) {
    const derived = read(derivedPath);
    const baseSrc = read(basePath);
    const base = code(baseSrc);
    const derivedName = derivedPath.replace(/^.*\/|\.qml$/g, "");
    const baseName = basePath.replace(/^.*\/|\.qml$/g, "");
    eq(derivedName + " builds on " + baseName, new RegExp("^" + baseName + " \\{$", "m").test(derived), true);
    const parts = [...derived.matchAll(/^\s+id: (\w+)$/gm)].map(m => m[1]).filter(id => id !== "scene" && id !== "body");
    const aliases = [...derived.matchAll(/property alias (\w+):/g)].map(m => m[1]);
    eq(derivedName + " names its parts", parts.length > 5, true);
    for (const name of parts.concat(aliases, extra))
        eq(baseName + " does not read " + name, new RegExp("\\b" + name + "\\b").test(base), false);
    const declared = src => [...code(src).matchAll(/property (?:alias|\w+) (\w+)/g)].map(m => m[1]);
    const both = declared(derived).filter(p => declared(baseSrc).includes(p));
    eq(derivedName + ": no property declared twice", both.join(","), "");
}

split("components/scene/OrbitScene.qml", "components/scene/OrbitState.qml", ["orbitRoot", "cardOpen", "detailOpen", "looking", "awake", "canStepBack", "menuOpen"]);
// The body's motion writes these; its state never depends on them
split("components/device/DeviceBody.qml", "components/device/BodyState.qml", ["focused", "focusScale", "popScale", "shakeX", "swallowScale", "hovered", "dragging"]);

// Reduce motion: every Behavior and Transition of a device carries the motion
// gate in its own `enabled:` (the scene's `motion`, or EarbudsTrio's `animate`,
// which includes it), so a value snaps instead of easing. The block is read up
// to its closing brace, so a gate on a nested animation does not count.
let gated = 0;
for (const file of list("components/device", ".qml")) {
    const src = code(read("components/device/" + file));
    for (const m of src.matchAll(/^\s*(Behavior on \w+|Transition) \{/gm)) {
        let depth = 0, end = m.index + m[0].length - 1;
        for (; end < src.length; end++) {
            depth += src[end] === "{" ? 1 : src[end] === "}" ? -1 : 0;
            if (depth === 0)
                break;
        }
        let own = src.slice(m.index + m[0].length, end);
        while (/\{[^{}]*\}/.test(own))
            own = own.replace(/\{[^{}]*\}/g, "");
        const line = src.slice(0, m.index + m[0].search(/\S/)).split("\n").length;
        eq(file + ":" + line + " " + m[1].trim() + " is gated on motion", /^\s*enabled:.*(\.motion\b|\banimate\b)/m.test(own), true);
        gated++;
    }
}
// The pattern still finds them: a format change would pass with zero checks
eq("the device Behaviors are found", gated >= 15, true);

done();
