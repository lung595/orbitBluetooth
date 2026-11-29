.pragma library
.import "DeviceCatalog.js" as Catalog

// What the small surfaces say about the connected devices at a glance: the
// Control Center tile's subtitle and icon, the bar pill's battery, and when
// the desktop widget is too small for the orbit (its watch face). Pure,
// tested by tests/tile.test.js.

var WATCH_UNDER = 240;      // px: a desktop widget whose smaller side is under this shows the watch face

// The word the tile gives a noise-control mode; off says nothing
var ANC_WORDS = { "nc": "ANC", "ambient": "Ambient", "adaptive": "Adaptive" };

// A Material Symbols name for each glyph kind (Catalog.resolve), for the tile
var ICONS = {
    headphones: "headphones", headphonesSlim: "headphones", headphonesPremium: "headphones",
    headset: "headset_mic",
    earbudsStem: "earbuds", earbudsRound: "earbuds", earbudsCase: "earbuds",
    speaker: "speaker", speakerTall: "speaker", soundbar: "speaker",
    mouse: "mouse", mouseErgo: "mouse", mouseGaming: "mouse", trackpad: "trackpad_input",
    keyboard: "keyboard", gamepad: "sports_esports", pen: "stylus",
    watch: "watch", watchRound: "watch", glasses: "eyeglasses", vr: "view_in_ar",
    tablet: "tablet", phone: "smartphone", laptop: "laptop", desktop: "desktop_windows",
    tv: "tv", car: "directions_car"
};

// A device's battery in %, or -1: BlueZ's own, else UPower's reading that the
// daemon publishes (`power`, by address)
// shortcut: a headset that reports its level only over its noise-control
// channel shows none here (the orbit does), upgrade if the tile should too
function level(device, power) {
    if (!device)
        return -1;
    if (device.batteryAvailable)
        return Math.round(device.battery * 100);
    const p = power ? power[device.address] : null;
    return p && typeof p.percentage === "number" ? Math.round(p.percentage) : -1;
}

// The lowest battery among `devices`, or -1 when none tells
function lowest(devices, power) {
    const levels = (devices || []).map(d => level(d, power)).filter(l => l >= 0);
    return levels.length ? Math.min.apply(null, levels) : -1;
}

// The device the tile is about: the first audio one, else the first
function top(devices, overrides) {
    const list = devices || [];
    return list.find(d => Catalog.families[Catalog.resolve(d, overrides)] === "audio") || list[0] || null;
}

// The tile's one line, most important first: "WH-1000XM6 · 72% · ANC", and
// "+1" when more devices are connected. Not cut: DMS elides what does not fit.
// `globals` is what the daemon publishes (power, anc); `ancOn` the setting.
function subtitle(available, enabled, devices, overrides, globals, ancOn) {
    if (!available)
        return "Unavailable";
    if (!enabled)
        return "Off";
    const d = top(devices, overrides);
    if (!d)
        return "No devices";
    const g = globals || {};
    const parts = [Catalog.deviceName(d) || d.address];
    const pct = level(d, g.power);
    if (pct >= 0)
        parts.push(pct + "%");
    const snap = ancOn && g.anc ? g.anc[d.address] : null;
    // shortcut: the mode is the last one the headset reported, upgrade if it goes stale between sessions
    const word = snap && snap.state ? ANC_WORDS[snap.state.mode] : "";
    if (word)
        parts.push(word);
    if (devices.length > 1)
        parts.push("+" + (devices.length - 1));
    return parts.join(" · ");
}

// The tile's icon while Bluetooth is on: what the first device is, else the plain rune
function icon(devices, overrides) {
    const d = top(devices, overrides);
    return d ? ICONS[Catalog.resolve(d, overrides)] || "bluetooth_connected" : "bluetooth";
}

// The desktop widget shows its watch face, not the orbit
function watchMode(width, height) {
    return Math.min(width, height) < WATCH_UNDER;
}
