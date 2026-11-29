.pragma library
.import "../together/Member.js" as Member
.import "../common/Address.js" as Address

// The memory of the new-device offer (3.0), so the Connect card stops coming
// back for headphones the user waved away or that are only a neighbour's:
// closed once, a device is not offered for QUIET_FIRST days, then QUIET_AGAIN
// days after every later close; seen on NEIGHBOUR_DAYS different days without
// ever being connected, it is a neighbour's and never offered. Pure logic,
// tested by tests/offers.test.js; OrbitOffer.qml records and asks.
// Privacy first (value 5): a device is kept only as a short hash of its
// address (a seed of its own), with whole days (days since 1970, no clock
// time), never a name; at most MAX devices, each forgotten FORGET_AFTER days
// after it was last seen. It never leaves the machine; the uninstall sweep
// erases it with the rest of the settings.
// An entry: { t: day last seen, s: days seen, i: times closed, u: quiet until (day) }

var QUIET_FIRST = 7;
var QUIET_AGAIN = 30;
var NEIGHBOUR_DAYS = 3;
var FORGET_AFTER = 90;
var MAX = 64;
var DAY_MS = 86400000;
// Unrelated to Member's and Habits' seeds: the same address never gives the
// same hash in two memories
var SEED = 2246822519;
var TAG = /^[0-9a-f]{8}$/;

// Days since 1970 of a time in ms
function dayOf(ms) {
    return Number.isFinite(ms) && ms > 0 ? Math.floor(ms / DAY_MS) : 0;
}

// The only form of a device that is stored: 8 hex digits, "" when `address`
// is not a Bluetooth address
function tag(address) {
    const key = Address.key(address);
    return key ? Member.hash(key, SEED) : "";
}

// A copy with only what this module could have written, without the devices
// unseen for more than FORGET_AFTER days, and at most MAX (the most recently
// seen kept): a malformed entry is dropped, never trusted, and no quiet runs
// longer than QUIET_AGAIN days
function clean(memory, today) {
    const source = memory && typeof memory === "object" && !Array.isArray(memory) ? memory : {};
    const ok = n => Number.isInteger(n) && n >= 0;
    const kept = Object.keys(source).slice(0, MAX * 4).filter(k => {
        const e = source[k];
        return TAG.test(k) && e && ok(e.t) && ok(e.s) && ok(e.i) && ok(e.u) && today - e.t <= FORGET_AFTER;
    });
    // Ties by hash: the same devices always come out in the same order, so a
    // memory that did not change compares equal (QML's sort is not stable)
    kept.sort((a, b) => source[b].t - source[a].t || (a < b ? -1 : 1));
    const out = {};
    for (const k of kept.slice(0, MAX))
        out[k] = { "t": source[k].t, "s": source[k].s, "i": source[k].i, "u": Math.min(source[k].u, today + QUIET_AGAIN) };
    return out;
}

// After `addresses` were seen on `today`: each counts one more day, once a day
function seen(memory, addresses, today) {
    const out = clean(memory, today);
    for (const address of addresses) {
        const t = tag(address);
        if (!t)
            continue;
        const e = out[t] || { "t": today, "s": 0, "i": 0, "u": 0 };
        out[t] = { "t": today, "s": e.s + (e.s === 0 || e.t !== today ? 1 : 0), "i": e.i, "u": e.u };
    }
    return clean(out, today);
}

// After the user closed the offer of `address` on `today`: quiet for
// QUIET_FIRST days the first time, QUIET_AGAIN days every later time
function closed(memory, address, today) {
    const out = clean(memory, today);
    const t = tag(address);
    if (!t)
        return out;
    const e = out[t] || { "t": today, "s": 1, "i": 0, "u": 0 };
    out[t] = { "t": today, "s": e.s, "i": e.i + 1, "u": today + (e.i === 0 ? QUIET_FIRST : QUIET_AGAIN) };
    return clean(out, today);
}

// Without `addresses`: a device that was paired or connected is the user's,
// whatever was remembered of it
function forget(memory, addresses, today) {
    const out = clean(memory, today);
    for (const address of addresses)
        delete out[tag(address)];
    return out;
}

// Whether `address` must not be offered on `today`: closed not long ago, or
// a neighbour's
function quiet(memory, address, today) {
    const e = clean(memory, today)[tag(address)];
    return !!e && (e.u > today || e.s >= NEIGHBOUR_DAYS);
}
