// The bar pill's mini-orbit (MiniOrbit.js), also the desktop watch face's: where
// the glyphs sit at rest and how they move on a connect, a disconnect and Bluetooth off.
// Run from the plugin root: gjs tests/miniOrbit.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const M = load("MiniOrbit.js");
const P = load("Perspective.js");

const near = v => Math.round(v * 1000) / 1000;
const deg = a => near(((a * 180 / Math.PI) % 360 + 360) % 360);
const settle = res => res.glyphs.filter(p => !p.gone);

eq("ease: 0 and 1 at the ends, out of range clamped, fast first", [M.ease(0), M.ease(1), M.ease(-1), M.ease(2), M.ease(0.5) > 0.5], [0, 1, 0, 1, true]);
eq("wrap: into (-PI, PI], the short way round", [M.wrap(Math.PI), M.wrap(-Math.PI), M.wrap(1.5 * Math.PI), M.wrap(-1.5 * Math.PI), M.wrap(0.25)].map(near), [near(Math.PI), near(Math.PI), near(-Math.PI / 2), near(Math.PI / 2), 0.25]);

// The pill as it appears: one glyph on the right, beside the icon
let one = M.plan([], 1, ["a"], -M.TURN, true);
eq("at rest: one glyph on the orbit's side, whole", settle(one).map(p => [deg(p.a1), p.r1, p.o1]), [[0, 1, 1]]);
eq("a new glyph comes in from the pill's edge, unseen, riding the third of a turn", [one.glyphs[0].r0, one.glyphs[0].o0, deg(one.glyphs[0].a1 - one.glyphs[0].a0)], [M.EDGE, 0, 120]);

// A second device connects: the orbit turns on to the other side, the new one rides a third in
const two = M.plan(settle(one), 1, ["a", "b"], one.phase, true);
eq("connect: with two, the glyph in place turns on to the other side", [deg(two.glyphs[0].a0), deg(two.glyphs[0].a1)], [0, 180]);
eq("connect: the new one lands opposite it", [deg(two.glyphs[1].a1), two.glyphs[1].r0, two.glyphs[1].r1, deg(two.glyphs[1].a1 - two.glyphs[1].a0)], [0, M.EDGE, 1, 120]);

// The first one goes: the other stays where it is, the leaver slides out to the edge
const left = M.plan(two.glyphs, 1, ["b"], two.phase, true);
eq("disconnect: no turn, the glyph that stays does not move", [deg(left.glyphs[0].a0), deg(left.glyphs[0].a1)], [0, 0]);
eq("disconnect: the leaver keeps its angle and fades out at the edge", [left.glyphs[1].gone, deg(left.glyphs[1].a1), left.glyphs[1].r1, left.glyphs[1].o1], [true, 180, M.EDGE, 0]);

// Three, then the first goes: the two left go back to the sides, each the short way
const three = settle(M.plan(settle(two), 1, ["a", "b", "c"], two.phase, true));
const rest = M.plan(three, 1, ["b", "c"], 0, true);
eq("respacing: the two left end on the sides", settle(rest).map(p => deg(p.a1)).sort((x, y) => x - y), [0, 180]);
eq("respacing: each the short way", settle(rest).every(p => Math.abs(p.a1 - p.a0) <= Math.PI + 1e-9), true);
// The flat ellipse: on its near or far point a glyph covers the icon or hides behind it
const clear = gs => gs.every(p => Math.abs(Math.cos(p.a1)) >= 0.5 - 1e-9);
eq("at rest no glyph sits on the icon: one or two on the sides, three a twelfth of a turn off", [settle(one), settle(two), three, settle(rest)].map(clear), [true, true, true, true]);
eq("rest: with three, a sixth of a turn apart from the sides; none left, the turn kept", [deg(M.rest(0.4, 3)), deg(M.rest(2.2, 2)), deg(M.rest(-0.2, 1)), M.rest(0.7, 0)], [0, 180, 0, 0.7]);

// Bluetooth off: every glyph sinks into the icon
const off = M.plan(settle(two), 1, [], two.phase, false);
eq("Bluetooth off: every glyph sinks into the icon and fades", off.glyphs.map(p => [p.gone, p.r1, p.o1]), [[true, 0, 0], [true, 0, 0]]);
// The devices dropped first: they were heading for the edge; then they sink from where they are
const dropped = M.plan(settle(two), 1, [], two.phase, true);
const sunk = M.plan(dropped.glyphs, 0.5, [], dropped.phase, false);
eq("a glyph already leaving turns toward the icon from where it was", sunk.glyphs.map(p => [near(p.r0), p.r1]), [[near((1 + M.EDGE) / 2), 0], [near((1 + M.EDGE) / 2), 0]]);

// Interrupted half way, a move starts from where the glyph is, never from a jump,
// and still ends where it was going
const half = M.plan(two.glyphs, 0.5, ["a", "b"], two.phase, true);
eq("a change half way starts from where each glyph is", half.glyphs.map(p => near(p.a0)), two.glyphs.map(p => near(M.at(p, 0.5).a)));
eq("a change half way that changes nothing still ends where it was going", [half.glyphs.map(p => deg(p.a1)), deg(half.phase)], [two.glyphs.map(p => deg(p.a1)), deg(two.phase)]);
const settledNow = M.plan(one.glyphs, 0, ["a"], one.phase, true);
eq("planning again before a glyph has moved keeps its third of a turn", deg(settledNow.glyphs[0].a1), 0);

// The look: the profile view's camera, far smaller and paler, sinking shrinks
const front = M.place(24, 10, 20, Math.PI / 2, 1), back = M.place(24, 10, 20, -Math.PI / 2, 1), side = M.place(24, 10, 20, 0, 1);
eq("place: the orbit is 0.95 icon wide each side and flat as the profile view", [near(side.x - 24), near(front.y - 10)], [19, near(19 * P.FLAT)]);
eq("place: the near glyph is bigger and keeps its colour, the far one smaller and paler", [front.depth, back.depth, front.size > side.size && side.size > back.size, front.haze, near(back.haze)], [1, -1, true, 1, 0.6]);
eq("place: on the side a glyph is about 9 px for a 20 px icon", near(side.size), 9);
eq("place: sinking shrinks it to nothing at the centre", [M.place(24, 10, 20, 0, 0).size, M.place(24, 10, 20, 0, 0).x], [0, 24]);
eq("place: at the edge it reaches the pill's border (2.4 icons wide)", near(M.place(24, 10, 20, 0, M.EDGE).x), near(24 + 19 * M.EDGE));
// The desktop watch face (WatchOrbit) draws the same ring with a bigger icon
const watch = M.place(100, 100, 60, 0, 1), watchFront = M.place(100, 100, 60, Math.PI / 2, 1);
eq("place: a watch face's 60 px icon gives the pill's ring three times bigger", [near(watch.x - 100), near(watch.size), near(watchFront.y - 100), watchFront.haze], [57, near(side.size * 3), near(57 * P.FLAT), 1]);

done();
