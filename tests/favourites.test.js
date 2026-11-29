// The card's star: who is a favourite, how one is starred or not, and which devices Orbit asks BlueZ to connect.
// Run from the plugin root: gjs tests/favourites.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const Fav = load("Favourites.js");

const XM = "AA:BB:CC:DD:EE:01", AV = "AA:BB:CC:DD:EE:02";

// --- Who is one --------------------------------------------------------------------
eq("isFavourite: starred, in any spelling of the address", [XM, XM.toLowerCase(), XM.replace(/:/g, "_")].map(a => Fav.isFavourite({ [XM]: true }, a)), [true, true, true]);
eq("isFavourite: another device, junk or no store is none", [Fav.isFavourite({ [XM]: true }, AV), Fav.isFavourite({ [XM]: true }, ""), Fav.isFavourite({ [XM]: true }, "__proto__"), Fav.isFavourite(null, XM), Fav.isFavourite([XM], XM), Fav.isFavourite("x", XM)], Array(6).fill(false));
eq("isFavourite: only true counts (a hand-edited file)", [Fav.isFavourite({ [XM]: "yes" }, XM), Fav.isFavourite({ [XM]: 1 }, XM)], [false, false]);

// --- Starring ----------------------------------------------------------------------
eq("set: stars under the one spelling", Fav.set({}, XM.toLowerCase(), true), { [XM]: true });
eq("set: a second star is added", Object.keys(Fav.set({ [XM]: true }, AV, true)), [XM, AV]);
eq("set: unstarring removes it, a missing one changes nothing", [Fav.set({ [XM]: true, [AV]: true }, XM, false), Fav.set({ [XM]: true }, AV, false)], [{ [AV]: true }, { [XM]: true }]);
eq("set: what is given is never changed", (() => { const s = { [XM]: true }; Fav.set(s, AV, true); Fav.set(s, XM, false); return JSON.stringify(s); })(), JSON.stringify({ [XM]: true }));
eq("set: a thing that is no address is not stored", ["x", "x; rm -rf /", "alsa_output.usb", "", undefined, null, 5].map(a => Object.keys(Fav.set({}, a, true)).length), Array(7).fill(0));
const full = {};
for (let i = 0; i < Fav.MAX; i++)
    full["AA:BB:CC:DD:" + (100 + i).toString(16).toUpperCase().padStart(2, "0").slice(-2) + ":" + (i % 256).toString(16).toUpperCase().padStart(2, "0")] = true;
eq("set: a full store takes no new star, keeps its own", [Object.keys(Fav.set(full, "11:22:33:44:55:66", true)).length, Object.keys(Fav.set(full, Object.keys(full)[0], true)).length], [Fav.MAX, Fav.MAX]);

// --- Which devices to connect --------------------------------------------------------
const dev = o => Object.assign({ "address": XM, "paired": true, "bonded": false, "connected": false, "blocked": false, "pairing": false }, o);
const store = { [XM]: true };
eq("wanted: a starred, paired, idle device", Fav.wanted(dev({}), store), true);
eq("wanted: bonded only counts as paired", Fav.wanted(dev({ "paired": false, "bonded": true }), store), true);
eq("wanted: never a device that is connected, blocked, pairing, unpaired or not starred", [dev({ "connected": true }), dev({ "blocked": true }), dev({ "pairing": true }), dev({ "paired": false }), dev({ "address": AV })].map(d => Fav.wanted(d, store)), Array(5).fill(false));
eq("wanted: no device", Fav.wanted(null, store), false);

done();
