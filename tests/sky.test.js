// The starfield's sky: the seeded stars, the live ones, the nebulae's breath,
// the near plane's drift and the satellite.
// Run from the plugin root: gjs tests/sky.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const S = load("Sky.js");

const w = 544, h = 464;
const all = S.stars(w, h, 1, false);
const glass = S.stars(824, 624, 1, true);

// --- the painted stars ----------------------------------------------------------------
eq("stars: the same sky every time", JSON.stringify(S.stars(w, h, 1, false)) === JSON.stringify(all), true);
// The sky the popout always had (seed 1337): its first star and how many there are
eq("stars: the seeded field is the one painted before (count, first star)", [all.length, all[0].i, Math.round(all[0].x * 100), Math.round(all[0].y * 100)], [180, 0, Math.round(1337 * 16807 % 2147483647 / 2147483647 * w * 100), Math.round(1337 * 16807 % 2147483647 * 16807 % 2147483647 / 2147483647 * h * 100)]);
eq("stars: denser with the density factor", S.stars(w, h, 1.6, false).length > all.length, true);
eq("stars: on the glass, those faded out are left out, the others carry their fade", [glass.every(s => s.a >= 0.03 && s.fade <= 1), glass.some(s => s.fade < 1)], [true, true]);

// --- the frame -------------------------------------------------------------------------
eq("inFrame: the middle and an inner edge are in, the margin and a rounded corner are not", [S.inFrame(w / 2, h / 2, w, h, 12, 12), S.inFrame(12, h / 2, w, h, 12, 12), S.inFrame(6, h / 2, w, h, 12, 12), S.inFrame(13, 13, w, h, 12, 12), S.inFrame(24, 24, w, h, 12, 12)], [true, true, false, false, true]);
eq("inFrame: no inset and no radius is the whole sky", [S.inFrame(0, 0, w, h, 0, 0), S.inFrame(w, h, w, h, 0, 0)], [true, true]);

// --- the live stars ----------------------------------------------------------------
const live = S.live(all, w, h, 12, 12);
const rest = all.filter(s => !live.some(l => l.i === s.i));
eq("live: the LIVE biggest stars, biggest first", [live.length, live.every((s, k) => k === 0 || live[k - 1].r >= s.r), Math.min(...live.map(s => s.r)) >= Math.max(...rest.filter(s => S.inFrame(s.x, s.y, w, h, 12, 12)).map(s => s.r))], [S.LIVE, true, true]);
eq("live: each at its painted place, size, alpha and tint, inside the frame", live.every(s => {
    const p = all.find(a => a.i === s.i);
    return p.x === s.x && p.y === s.y && p.r === s.r && p.a === s.a && p.tinted === s.tinted && S.inFrame(s.x, s.y, w, h, 12, 12);
}), true);
eq("live: on the glass, only stars well inside the vignette", S.live(glass, 824, 624, 0, 0).every(s => s.fade > 0.5), true);
const tw = [];
for (let t = 0; t < 400; t += 0.37)
    tw.push(S.twinkle(live[0], t));
eq("twinkle: between 0.2 and 1 of the painted alpha, and it moves", [Math.min(...tw) >= 0.2, Math.max(...tw) <= 1, Math.max(...tw) - Math.min(...tw) > 0.5], [true, true, true]);
eq("twinkle: each star has its own pace", new Set(live.map(s => s.s1.toFixed(3))).size, live.length);

// --- the nebulae -----------------------------------------------------------------------
eq("nebulae: three in the popout, two pulled inward on the glass", [S.nebulae(false).length, S.nebulae(true).length], [3, 2]);
eq("breath: at rest a nebula shows the alpha nebulae() gives", S.REST * S.PEAK, 1);
const br = [];
for (let t = 0; t < 300; t += 1)
    br.push(S.breath(1, t));
eq("breath: ± 25 % around the painted alpha, ± 8 px across, never over opacity 1", [Math.min(...br.map(b => b.opacity)) >= 0.6 - 1e-9, Math.max(...br.map(b => b.opacity)) <= 1, Math.max(...br.map(b => Math.abs(b.dx))) <= 8, Math.max(...br.map(b => Math.abs(b.dx))) > 7], [true, true, true, true]);
eq("breath: each nebula on its own phase", S.breath(0, 10).opacity !== S.breath(1, 10).opacity, true);

// --- the near plane --------------------------------------------------------------------
eq("drift: at most 6 px across and 3 px down", [Math.abs(S.drift(52.36).x) <= 6, Math.abs(S.drift(52.36).x) > 5.9, S.drift(0).y], [true, true, 3]);
// Starfield takes the near plane's stars this far inside the frame: carried by
// their drift and the popout's lean (a corner drag), they still never leave it
const far = Math.hypot(S.DRIFT_X, S.DRIFT_Y) + 0.025 * Math.hypot(w - 24, h - 24) / 2;
const mx = S.DRIFT_X + 0.025 * (w - 24) / 2, my = S.DRIFT_Y + 0.025 * (h - 24) / 2;
const near = all.filter(s => S.inFrame(s.x, s.y, w, h, 12 + far, 12));
eq("drift: a near star kept that far in stays in the rounded frame", [near.length > 0, near.every(s => [[mx, my], [mx, -my], [-mx, my], [-mx, -my]].every(([dx, dy]) => S.inFrame(s.x + dx, s.y + dy, w, h, 12, 12)))], [true, true]);

// --- the satellite ---------------------------------------------------------------------
eq("satellite: one pass of 9 s every 97 s", [!!S.satellite(0.5, w, h), !!S.satellite(8.9, w, h), S.satellite(9, w, h), S.satellite(96, w, h), !!S.satellite(97.5, w, h)], [true, true, null, null, true]);
const ends = n => [S.satellite(n * S.SAT_EVERY, w, h), S.satellite(n * S.SAT_EVERY + S.SAT_CROSS - 1e-6, w, h)];
eq("satellite: every pass starts and ends beyond the sky, so it never pops in", [0, 1, 2, 3, 4, 5].every(n => ends(n).every(p => !S.inFrame(p.x, p.y, w, h, 1, 0))), true);
eq("satellite: another pass, another path", JSON.stringify(ends(0)[0]) !== JSON.stringify(ends(1)[0]), true);
const mid = S.satellite(4.5, w, h);
eq("satellite: a straight line, the middle of the pass halfway between its ends", [Math.round(mid.x - (ends(0)[0].x + ends(0)[1].x) / 2), Math.round(mid.y - (ends(0)[0].y + ends(0)[1].y) / 2)], [0, 0]);
const al = [];
for (let t = 0; t < 9; t += 0.1)
    al.push(S.satellite(t, w, h).a);
eq("satellite: a slight blink, never brighter than 0.5", [Math.max(...al) <= 0.5, Math.min(...al) >= 0.3, Math.max(...al) - Math.min(...al) > 0.1], [true, true, true]);

done();
