.pragma library
.import "../radar/RadarRandom.js" as Rand

// The starfield's sky: every star it paints, and where the moving parts of the
// living sky are at a moment of the scene's clock (the twinkling stars, the
// breathing nebulae, the near plane, the satellite). Pure: Starfield.qml only
// paints or places what is here. Tested by tests/sky.test.js.

var SEED = 1337;      // the same sky at every opening
var LIVE = 14;        // the biggest stars, drawn as items that twinkle
var PEAK = 1.25;      // a nebula is drawn this much brighter, its opacity breathes under 1
var REST = 0.8;       // the opacity at rest, where it shows the alpha nebulae() gives (REST × PEAK = 1)
var SAT_EVERY = 97;   // s between two passes of the satellite
var SAT_CROSS = 9;    // s it takes to cross the sky
var DRIFT_X = 6;      // px the near plane drifts across, at most
var DRIFT_Y = 3;      // and down

// 1 in the middle, easing to 0 at the edges (the desktop glass only)
function fade(x, y, w, h, vignette) {
    if (!vignette)
        return 1;
    const n = Math.hypot((x - w / 2) / (w / 2), (y - h / 2) / (h / 2));
    const t = Math.min(1, Math.max(0, (0.95 - n) / 0.45));
    return t * t * (3 - 2 * t);
}

// Is (x, y) inside the frame the painted sky is clipped to: `inset` px in from
// the edges, with rounded corners of `radius` (0, 0: the whole sky)
function inFrame(x, y, w, h, inset, radius) {
    if (x < inset || y < inset || x > w - inset || y > h - inset)
        return false;
    const dx = Math.max(inset + radius - x, 0, x - (w - inset - radius));
    const dy = Math.max(inset + radius - y, 0, y - (h - inset - radius));
    return dx * dx + dy * dy <= radius * radius;
}

// Every star of a w × h sky in paint order, from the seeded generator the sky
// always had: {i, x, y, r, a (the fade included), tinted, big, fade}. Stars too
// faint to paint are left out, after drawing their numbers, so the others stay put.
function stars(w, h, density, vignette) {
    let seed = SEED;
    const rnd = () => {
        seed = (seed * 16807) % 2147483647;
        return seed / 2147483647;
    };
    const count = Math.round(w * h / 1400 * density);
    const list = [];
    for (let i = 0; i < count; i++) {
        const x = rnd() * w, y = rnd() * h;
        const big = rnd() > 0.93;
        const r = big ? 0.9 + rnd() * 0.6 : 0.35 + rnd() * 0.5;
        const f = fade(x, y, w, h, vignette);
        const a = (big ? 0.55 + rnd() * 0.35 : 0.15 + rnd() * 0.4) * f;
        const tinted = rnd() > 0.8;
        if (a < 0.03)
            continue;
        list.push({ "i": i, "x": x, "y": y, "r": r, "a": a, "tinted": tinted, "big": big, "fade": f });
    }
    return list;
}

// The LIVE biggest stars of `list` that are seen whole (inside the frame,
// and on the desktop glass well inside its vignette), each with its own two
// paces (s1, s2) and phases (p, q) for twinkle()
function live(list, w, h, inset, radius) {
    const rnd = Rand.random(SEED);
    return list.filter(s => s.fade > 0.5 && inFrame(s.x, s.y, w, h, inset, radius)).sort((a, b) => b.r - a.r || a.i - b.i).slice(0, LIVE).map(s => Object.assign({}, s, {
                "s1": 0.7 + rnd(),
                "s2": 0.7 + rnd(),
                "p": rnd() * 2 * Math.PI,
                "q": rnd() * 2 * Math.PI
            }));
}

// A live star's share of its painted alpha at a moment (0.2 .. 1): two
// sines whose paces never line up, so the twinkle does not repeat
function twinkle(s, clock) {
    return 0.6 + 0.4 * Math.sin(clock * s.s1 + s.p) * Math.sin(clock * s.s2 * 0.37 + s.q);
}

// The nebulae: [x, y (shares of the sky), radius (share of its longer side),
// tint (1 or 2), alpha in the middle]. Pulled inward on the desktop glass so
// they never hit an edge.
function nebulae(vignette) {
    return vignette ? [[0.32, 0.36, 0.34, 1, 0.09], [0.68, 0.64, 0.36, 2, 0.07]] : [[0.18, 0.25, 0.55, 1, 0.10], [0.85, 0.78, 0.6, 2, 0.08], [0.6, 0.1, 0.35, 1, 0.05]];
}

// Nebula k's breath at a moment: its opacity (0.6 .. 1, so 0.75 .. 1.25 ×
// the painted alpha once PEAK is applied) and how far its middle has drifted
// across (± 8 px), on slow cycles of 50 to 90 s, each nebula on its own phase
var BREATH = [[61, 0, 83, 1.3], [73, 2.1, 59, 4], [89, 4.2, 67, 0.7]];
function breath(k, clock) {
    const b = BREATH[k % BREATH.length];
    return {
        "opacity": REST + 0.2 * Math.sin(clock * 2 * Math.PI / b[0] + b[1]),
        "dx": 8 * Math.sin(clock * 2 * Math.PI / b[2] + b[3])
    };
}

// How far the near plane of stars has drifted at a moment
function drift(clock) {
    return {
        "x": DRIFT_X * Math.sin(clock * 0.03),
        "y": DRIFT_Y * Math.cos(clock * 0.023)
    };
}

// Where the satellite is at a moment, or null between two passes: one
// straight crossing of SAT_CROSS s every SAT_EVERY s, on a path drawn from the
// pass's number, ending beyond the sky on both sides; a slight blink, the light
// it catches as it turns. a: its alpha, at most 0.5.
function satellite(clock, w, h) {
    const n = Math.floor(clock / SAT_EVERY);
    const u = (clock % SAT_EVERY) / SAT_CROSS;
    if (u >= 1)
        return null;
    const rnd = Rand.random(SEED + n);
    const ang = rnd() * 2 * Math.PI;
    // How far the line passes from the middle, across its direction
    const off = (rnd() - 0.5) * 0.6 * Math.min(w, h);
    // Half the diagonal: the sky's length along any direction, seen from a line's middle
    const half = Math.hypot(w, h) / 2;
    const along = half * (2 * u - 1);
    return {
        "x": w / 2 - Math.sin(ang) * off + Math.cos(ang) * along,
        "y": h / 2 + Math.cos(ang) * off + Math.sin(ang) * along,
        "a": 0.5 * (0.8 + 0.2 * Math.sin(clock * 5))
    };
}
