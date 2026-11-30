// The ring as a radio knob: where the pointer is round the dial, the band a
// press grabs, the turn (drag and two-finger twist), the detents and the arming.
// Run from the plugin root: gjs tests/knob.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const K = load("Knob.js");
// A flat ring, like the orbit in perspective
const geo = { "cx": 200, "cy": 150, "rx": 150, "ry": 50 };
const round = v => Math.round(v * 1000) / 1000;

eq("the dial: top 0, right 90, bottom 180, left 270",
   [K.dialAt(geo, 200, 100), K.dialAt(geo, 350, 150), K.dialAt(geo, 200, 200), K.dialAt(geo, 50, 150)].map(round), [0, 90, 180, 270]);
eq("the dial reads the ellipse's frame: half way round the flat ring is 45",
   round(K.dialAt(geo, 200 + 150 * Math.SQRT1_2, 150 - 50 * Math.SQRT1_2)), 45);

eq("on the band at the top, the side and the bottom (OFF is reachable)",
   [K.onBand(geo, 200, 100, K.BAND), K.onBand(geo, 350, 150, K.BAND), K.onBand(geo, 200, 200, K.BAND), K.onBand(geo, 200, 208, K.BAND)], [true, true, true, true]);
eq("the band is wide enough to grab: 20 px over the top, 20 px past the side, 20 px inside the bottom",
   [K.onBand(geo, 200, 80, K.BAND), K.onBand(geo, 370, 150, K.BAND), K.onBand(geo, 200, 180, K.BAND)], [true, true, true]);
eq("off the band: the centre, the core, 30 px out",
   [K.onBand(geo, 200, 150, K.BAND), K.onBand(geo, 230, 150, K.BAND), K.onBand(geo, 380, 150, K.BAND), K.onBand(geo, 200, 70, K.BAND)], [false, false, false, false]);

eq("it rests at ON while on, at OFF while off", [K.rest(true), K.rest(false)], [0, 180]);
eq("a step turns by the pointer's move", K.step(30, 30, 50), 50);
eq("a step the short way round: 359 to 1 is +2", K.step(100, 359, 1), 102);
eq("...and 1 to 359 is -2", K.step(100, 1, 359), 98);
eq("a jump across the middle is capped at 40", [K.step(60, 0, 170), K.step(60, 170, 0)], [100, 20]);
eq("it stops at ON and at OFF", [K.step(170, 100, 140), K.step(10, 140, 100)], [180, 0]);
// The pointer goes counter-clockwise from the bottom to the top, 30 degrees a move
let back = 180;
for (let at = 180; at > 0; at -= 30)
    back = K.step(back, at, at - 30);
eq("turning back from OFF (counter-clockwise) reaches ON", back, 0);

eq("a twist adds up, clockwise toward OFF", [K.twist(0, 25), K.twist(K.twist(0, 25), 30)], [25, 55]);
eq("a twist back goes toward ON, and stops there", [K.twist(100, -30), K.twist(10, -30)], [70, 0]);
eq("a twist stops at OFF and is capped like a step", [K.twist(170, 30), K.twist(0, 90)], [180, 40]);

eq("7 detents, 0 at ON to 6 at OFF", [0, 14, 16, 90, 165, 180, 200].map(K.detent), [0, 0, 1, 3, 6, 6, 6]);
eq("armed at the far end only: OFF while on", [K.armed(177, true), K.armed(178, true), K.armed(180, true), K.armed(0, true)], [false, true, true, false]);
eq("...ON while off", [K.armed(3, false), K.armed(2, false), K.armed(0, false), K.armed(180, false)], [false, true, true, false]);

const pt = p => [round(p.x), round(p.y)];
eq("detent 0 at the top, 3 on the right, 6 at the bottom",
   [K.detentPoint(geo, 0), K.detentPoint(geo, 3), K.detentPoint(geo, 6)].map(pt), [[200, 100], [350, 150], [200, 200]]);
eq("a point round the dial is read back as its angle", round(K.dialAt(geo, K.pointAt(geo, 120).x, K.pointAt(geo, 120).y)), 120);

eq("the ring is full at ON and pale at OFF, the off ring's 0.3", [K.warmth(0), round(K.warmth(90)), round(K.warmth(180))], [1, 0.65, 0.3]);

done();
