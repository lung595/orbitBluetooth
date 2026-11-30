// The memory of the new-device offer (3.0): what is stored (hashes and day numbers only), the quiet
// after a close (7 days, then 30), the neighbour rule (3 days seen, never connected), forgetting
// after 90 days unseen, the bound, and that a paired or connected device is let go.
// Run from the plugin root: gjs tests/offers.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const Offers = load("Offers.js");
const Habits = load("Habits.js");

// Made-up headsets
const A = "AA:BB:CC:DD:EE:01", B = "AA:BB:CC:DD:EE:02";
const DAY = 20000;

// --- What is stored ----------------------------------------------------------------------------------------------
const one = Offers.seen({}, [A], DAY);
const tagA = Offers.tag(A);
eq("a device is kept as 8 hex digits only", Object.keys(one).map(k => /^[0-9a-f]{8}$/.test(k)), [true]);
eq("its entry is day numbers and counts", one[tagA], { t: DAY, s: 1, i: 0, u: 0 });
eq("nothing of the address in what is stored", /aa.?bb|ee.?01/i.test(JSON.stringify(one)), false);
eq("any spelling of an address gives the same hash", [Offers.tag("aa_bb_cc_dd_ee_01"), Offers.tag(A)], [tagA, tagA]);
eq("a hash of its own: never the one Learn my groups keeps", Offers.tag(A) === Habits.tag(A), false);
eq("not an address: nothing stored", Offers.seen({}, ["", "nope", null], DAY), {});
eq("dayOf: whole days since 1970", [Offers.dayOf(DAY * Offers.DAY_MS + 5), Offers.dayOf(NaN), Offers.dayOf(-1)], [DAY, 0, 0]);

// --- Days seen, the neighbour rule -------------------------------------------------------------------------------
eq("seen again the same day: still one day", Offers.seen(one, [A], DAY)[tagA].s, 1);
const day2 = Offers.seen(one, [A], DAY + 1);
eq("seen the next day: two days", day2[tagA], { t: DAY + 1, s: 2, i: 0, u: 0 });
eq("two days: still offered", Offers.quiet(day2, A, DAY + 1), false);
const day3 = Offers.seen(day2, [A], DAY + 5);
eq("a third day, never connected: a neighbour's, not offered", Offers.quiet(day3, A, DAY + 5), true);
eq("a neighbour stays one while it is around", Offers.quiet(Offers.seen(day3, [A], DAY + 60), A, DAY + 60), true);
eq("a device never seen is offered", Offers.quiet(day3, B, DAY), false);

// --- Closing the card --------------------------------------------------------------------------------------------
const closed1 = Offers.closed(one, A, DAY);
eq("closed once: quiet for 7 days", [Offers.quiet(closed1, A, DAY + 6), Offers.quiet(closed1, A, DAY + 7)], [true, false]);
eq("it counts the close", closed1[tagA].i, 1);
const closed2 = Offers.closed(closed1, A, DAY + 7);
eq("closed again: quiet for 30 days", [Offers.quiet(closed2, A, DAY + 36), Offers.quiet(closed2, A, DAY + 37)], [true, false]);
const closed3 = Offers.closed(closed2, A, DAY + 37);
eq("and 30 days after every later close", closed3[tagA].u, DAY + 67);
eq("a close remembers a device not seen before", Offers.closed({}, B, DAY)[Offers.tag(B)], { t: DAY, s: 1, i: 1, u: DAY + 7 });
eq("closing a non-address changes nothing", Offers.closed(one, "nope", DAY), one);

// --- Forgetting --------------------------------------------------------------------------------------------------
eq("paired or connected: let go at once", Offers.forget(Offers.seen(one, [B], DAY), [A], DAY), Offers.seen({}, [B], DAY));
eq("after 90 days unseen a device is forgotten", [Object.keys(Offers.seen(one, [], DAY + 90)).length, Object.keys(Offers.seen(one, [], DAY + 91)).length], [1, 0]);
eq("a forgotten neighbour is offered again", Offers.quiet(day3, A, DAY + 5 + 91), false);
const many = {};
for (let i = 0; i < Offers.MAX + 10; i++)
    many[("0000000" + i.toString(16)).slice(-8)] = { t: DAY - (i % 50), s: 1, i: 0, u: 0 };
const kept = Offers.clean(many, DAY);
eq("at most 64 devices", Object.keys(kept).length, Offers.MAX);
eq("the most recently seen are the ones kept", Math.min(...Object.values(kept).map(e => e.t)) >= DAY - 49, true);
// Seen the same day, in another order: the same memory, key for key (OrbitOffer
// writes it only when its text changed)
const sameDay = {}, reversed = {};
for (let i = 0; i < 12; i++)
    sameDay["abcdef" + ("0" + i.toString(16)).slice(-2)] = { t: DAY, s: 1, i: 0, u: 0 };
for (const k of Object.keys(sameDay).reverse())
    reversed[k] = sameDay[k];
eq("the order a memory was read in does not change it", JSON.stringify(Offers.clean(reversed, DAY)), JSON.stringify(Offers.clean(sameDay, DAY)));

// --- What is read back: only what this module could have written ------------------------------------------------
const hostile = {
    "notahash": { t: DAY, s: 1, i: 0, u: 0 },
    "0000000a": { t: "x", s: 1, i: 0, u: 0 },
    "0000000b": { t: DAY, s: -1, i: 0, u: 0 },
    "0000000c": null,
    "0000000d": { t: DAY, s: 1, i: 0, u: DAY + 100000 },
    "0000000e": { t: DAY, s: 1.5, i: 0, u: 0 }
};
eq("malformed entries are dropped, a quiet is never longer than 30 days", Offers.clean(hostile, DAY), { "0000000d": { t: DAY, s: 1, i: 0, u: DAY + 30 } });
eq("anything but an object reads as empty", [Offers.clean(null, DAY), Offers.clean([1], DAY), Offers.clean("x", DAY)], [{}, {}, {}]);
done();
