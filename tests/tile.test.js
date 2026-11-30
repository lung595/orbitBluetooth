// The small surfaces' glance (TileText.js): the Control Center tile's subtitle
// and icon, the bar pill's lowest battery, the desktop watch face's threshold.
// Run from the plugin root: gjs tests/tile.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const T = load("TileText.js");

const dev = (address, name, extra) => Object.assign({ "address": address, "name": name, "deviceName": name, "icon": "", "connected": true, "batteryAvailable": false, "battery": 0 }, extra || {});
const sony = dev("AA:01", "WH-1000XM6", { "icon": "audio-headphones", "batteryAvailable": true, "battery": 0.72 });
const mouse = dev("AA:02", "MX Master 3S", { "icon": "input-mouse", "batteryAvailable": true, "battery": 0.4 });
const pad = dev("AA:03", "Xbox Wireless Controller", { "icon": "input-gaming" });
const nc = { "anc": { "AA:01": { "state": { "mode": "nc" } } } };

eq("the adapter first: missing, then off, then nothing connected", [T.subtitle(false, true, [sony], {}, nc, true), T.subtitle(true, false, [sony], {}, nc, true), T.subtitle(true, true, [], {}, nc, true)], ["Unavailable", "Off", "No devices"]);
eq("one headset: name, battery, noise control, in that order", T.subtitle(true, true, [sony], {}, nc, true), "WH-1000XM6 · 72% · ANC");
eq("the headset leads even when it is not first, the others counted", T.subtitle(true, true, [mouse, pad, sony], {}, nc, true), "WH-1000XM6 · 72% · ANC · +2");
eq("no audio device: the first one", T.subtitle(true, true, [mouse, pad], {}, {}, true), "MX Master 3S · 40% · +1");
eq("a long name is not cut (DMS elides)", T.subtitle(true, true, [dev("AA:04", "Bose QuietComfort Ultra Earbuds")], {}, {}, true), "Bose QuietComfort Ultra Earbuds");
eq("no battery known: no percent", T.subtitle(true, true, [pad], {}, {}, true), "Xbox Wireless Controller");
eq("UPower's reading when BlueZ has none", T.subtitle(true, true, [pad], {}, { "power": { "AA:03": { "percentage": 55.4, "state": 2 } } }, true), "Xbox Wireless Controller · 55%");
eq("noise control off, ambient, adaptive", ["off", "ambient", "adaptive"].map(m => T.subtitle(true, true, [sony], {}, { "anc": { "AA:01": { "state": { "mode": m } } } }, true)), ["WH-1000XM6 · 72%", "WH-1000XM6 · 72% · Ambient", "WH-1000XM6 · 72% · Adaptive"]);
eq("no mode word with noise control turned off in the settings, or before the headset told", [T.subtitle(true, true, [sony], {}, nc, false), T.subtitle(true, true, [sony], {}, { "anc": { "AA:01": { "error": "x" } } }, true)], ["WH-1000XM6 · 72%", "WH-1000XM6 · 72%"]);
eq("a renamed device shows its new name", T.subtitle(true, true, [dev("AA:01", "My cans", { "deviceName": "WH-1000XM6", "icon": "audio-headphones" })], {}, {}, true), "My cans");

eq("icon by kind", [[sony], [mouse], [pad], [dev("AA:05", "Galaxy Buds2 Pro", { "icon": "audio-headset" })], [dev("AA:06", "Pixel 8", { "icon": "phone" })]].map(l => T.icon(l, {})), ["headphones", "mouse", "sports_esports", "earbuds", "smartphone"]);
eq("icon: the audio device leads, a glyph override counts, an unknown kind falls back", [T.icon([mouse, sony], {}), T.icon([mouse], { "AA:02": "keyboard" }), T.icon([dev("AA:07", "Thing")], {})], ["headphones", "keyboard", "bluetooth_connected"]);
eq("icon: nothing connected is the plain rune", T.icon([], {}), "bluetooth");
eq("every kind the catalog draws has an icon", Object.keys(load("DeviceCatalog.js").families).concat(["pen", "watch", "watchRound", "glasses", "vr", "tablet", "tv", "car"]).filter(k => !T.ICONS[k]), []);

eq("lowest battery: BlueZ or UPower, unknown ones skipped, -1 when none", [T.lowest([sony, mouse, pad], {}), T.lowest([sony, pad], { "AA:03": { "percentage": 9 } }), T.lowest([pad], {}), T.lowest([], {})], [40, 9, -1, -1]);

eq("watch face: the smaller side under 240 px", [T.watchMode(440, 380), T.watchMode(240, 240), T.watchMode(239, 600), T.watchMode(600, 200), T.watchMode(140, 140)], [false, false, true, true, true]);

done();
