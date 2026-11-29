import QtQuick
import "Physics.js" as Physics
import "../centre/Perspective.js" as Perspective
import "OnOff.js" as OnOff
import "../device/LabelSpread.js" as LabelSpread

// Drives the orbit scene: one step() moves every body and the black hole,
// advances the clocks, then decides how often the next step comes.
//  - display-synced (FrameAnimation) only during a gesture and its
//    aftermath: a running QML animation keeps every shell window (bars,
//    wallpaper...) redrawing at the display rate (rule 23);
//  - otherwise a plain Timer: 60 Hz for a fast effect (a comet, an open
//    card), 30 Hz for the drift, 20 Hz for Ambient alone on the desktop;
//  - nothing at all once the scene has settled.
// A Listen together at the centre rides this same step (the group's orbit,
// the camera's voyage, the sun's path, the beams): it adds no timer of its
// own, and neither does the ghost group that proposes one (its fade and its
// slot on the ring). The devices outside the group live in the sun's geometry
// then (the scene's own while there is no group): `geo`.
Item {
    id: physics
    required property var scene
    required property Repeater repeater  // the device bodies
    required property var card           // the detail card: a focused body becomes its glyph
    required property var centre         // a Listen together at the centre (OrbitCentre)
    required property var ghost          // the group the scene proposes (OrbitGhost)

    readonly property bool _stepping: scene.active && scene.visible && scene.width > 0 && !scene.settled
    readonly property bool _fullRate: !!scene.dragBody || _lively
    // Lively: a gesture's aftermath (a device released, snapping into or out
    // of the ring, flying to its card) stays display-synced until everything
    // has slowed down, so the motion is smooth to the very end.
    property bool _lively: false
    property real _calmFor: 0
    property bool _fxFast: false
    property bool _ambientOnly: false
    // The black hole moves with the same spring as the bodies; homeHash
    // orders it among the devices of the outer belt
    readonly property var _hole: ({
            "px": 0,
            "py": 0,
            "vx": 0,
            "vy": 0,
            "spawned": false,
            "homeHash": 0.62
        })

    // Addresses that already had a body in this view: BlueZ forgets an
    // unpaired device 30 s after a scan stops, and one found again is not news
    property var _shown: ({})

    function kick() {
        _lively = true;
        _calmFor = 0;
        scene.settled = false;
    }

    // Places a body for its first frame: thrown out of the core by the big
    // bang, spat out of the black hole, or at its own spot just outside the belt
    // (`slotAngle`: where its belt slot is)
    function _spawn(b, geo, slotAngle) {
        const from = scene.spawnFrom[b.address];
        if (scene.onOff.banging) {
            // It waits, unseen, for the burst; then its spring to its place
            // overshoots, which is the burst
            if (scene.onOff.t < OnOff.BURST)
                return;
            b.px = centre.host.x;
            b.py = centre.host.y;
            b.pop();
        } else if (from) {
            b.px = from.x;
            b.py = from.y;
            const next = Object.assign({}, scene.spawnFrom);
            delete next[b.address];
            scene.spawnFrom = next;
            b.pop();
        } else {
            // Found while scanning (not around when the view opened, never
            // shown in it before): it flies in from beyond the clipped edge
            // like a comet; with Reduce motion it starts where the others do
            // and only wears the "new" dot.
            // shortcut: any body first shown during a scan counts, so turning on
            // "Show unnamed" or "More devices" while scanning sends comets too;
            // tell them apart by the device's first sighting if anyone minds
            const news = scene.offerPrimed && scene.discovering && !b.connected && !b.paired && !_shown[b.address];
            const far = news && scene.motion ? 2.2 : 1.25;
            // A comet comes in on the ray of its own slot, so it falls straight
            // onto it instead of crossing the view
            const a = news ? slotAngle : b.homeHash * Math.PI * 2;
            b.px = geo.cx + Math.cos(a) * geo.rx * far;
            b.py = geo.cy + Math.sin(a) * geo.ry * far;
            if (news)
                b.arrive();
        }
        _shown[b.address] = true;
        b.spawned = true;
    }

    // Where body b wants to be this step, and how stiffly it gets there
    // (`held`: its place in the Listen together group, if it is in one)
    function _target(b, all, geo, inner, outer, innerPhase, outerPhase, amp, held) {
        const s = scene;
        let t;
        if (b.focused) {
            t = {
                "x": s.cx,
                "y": card.y + s.focusGlyphLift,
                "k": 150,
                "zeta": 0.78
            };
        } else if (b.dragging) {
            t = Physics.dragTarget(centre.geometryOf(b), b, s.dragX, s.dragY);
        } else if (held) {
            t = held;
        } else if (b.inSlot) {
            const slot = Physics.ringSlot(geo, inner.indexOf(b), inner.length, innerPhase);
            b.depth = slot.depth;
            t = {
                "x": slot.x,
                "y": slot.y,
                "k": 80,
                "zeta": 0.7
            };
        } else {
            const slot = Physics.beltSlot(geo, outer.indexOf(b), outer.length, outerPhase, b.homeHash, Physics.beltRadius(geo, b.signal), s.clock, amp);
            // No orbit to give it a depth: the lower on the screen, the nearer
            b.depth = Perspective.depthAt(geo, b.py);
            t = {
                "x": slot.x,
                "y": slot.y,
                "k": 70,
                "zeta": 0.58
            };
        }
        if (b.swallowing) {
            t = {
                "x": s.holeX,
                "y": s.holeY,
                "k": 260,
                "zeta": 0.9
            };
        } else if (b.imploding) {
            // Bluetooth went off: a point a little round and nearer the core,
            // from wherever it is now, which the spring winds into a spiral
            // (the core itself, so it works behind a group too)
            const h = centre.host;
            const p = OnOff.spiral(b.px - h.x, b.py - h.y, geo.rx, geo.ry);
            t = {
                "x": h.x + p.x,
                "y": h.y + p.y,
                "k": 50,
                "zeta": 0.9
            };
        } else if (b.leaving) {
            const a = Math.atan2(b.py - geo.cy, b.px - geo.cx);
            t.x = geo.cx + Math.cos(a) * geo.rx * 1.3;
            t.y = geo.cy + Math.sin(a) * geo.ry * 1.3;
            t.k = 30;
        }
        // Not while it falls in: separate keeps bodies off the core
        if (!b.dragging && !b.focused && !b.swallowing && !held && !b.imploding)
            Physics.separate(geo, b, t, all, !!s.focusBody, centre.core);
        if (!s.motion && !b.dragging)
            t.zeta = 1;
        return t;
    }

    // The place each name took on the last step (LabelSpread.spread's `last`)
    property var _labelPlaces: ({})
    // Whose name wins a crowded spot: the one in hand, then the one looked at
    function _labelRank(b) {
        return b.focused ? 0 : b.dragging ? 1 : b.hovered ? 2 : b.connected ? 3 : 4;
    }
    // Spreads the shown names so that none covers another (LabelSpread.js), and
    // glides each to its new place; true while one is still on its way
    function _spreadLabels(all, dt) {
        const s = scene;
        const shown = [];
        for (const b of all) {
            if (b.caption.shown)
                shown.push(b);
            else if (b.labelDx || b.labelDy || b.labelFlip) {
                b.labelDx = 0;
                b.labelDy = 0;
                b.labelFlip = false;
            }
        }
        if (!shown.length)
            return false;
        shown.sort((a, b) => _labelRank(a) - _labelRank(b) || (a.address < b.address ? -1 : 1));
        const boxes = shown.map(b => {
            const c = b.caption;
            const below = b.py + c.gap, over = b.py - c.gap - c.height;
            return {
                "key": b.address,
                "x": b.px - c.width / 2,
                "y": c.natural ? over : below,
                "w": c.width,
                "h": c.height,
                "alt": c.natural ? below : over
            };
        });
        const others = [];
        const host = s.world.hostLabel;
        if (host.text !== "" && host.opacity > 0.05)
            others.push({ "x": host.x, "y": host.y, "w": host.width, "h": host.height });
        const hole = s.holeLabel;
        if (hole) {
            const p = hole.mapToItem(s.world, 0, 0);
            others.push({ "x": p.x, "y": p.y, "w": hole.width, "h": hole.height });
        }
        const out = LabelSpread.spread(boxes, others, { "x": 0, "y": 0, "w": s.width, "h": s.height }, _labelPlaces);
        const places = {};
        const k = s.motion ? Math.min(1, dt * 12) : 1;
        let gliding = false;
        out.forEach((o, i) => {
            const b = shown[i];
            places[o.key] = o.place;
            // A change of side is a jump: the glide is for a move on the same side
            if (b.labelFlip !== o.flip) {
                b.labelFlip = o.flip;
                b.labelDx = o.dx;
                b.labelDy = o.dy;
                return;
            }
            const dx = Math.abs(o.dx - b.labelDx) < 0.5 ? o.dx : b.labelDx + (o.dx - b.labelDx) * k;
            const dy = Math.abs(o.dy - b.labelDy) < 0.5 ? o.dy : b.labelDy + (o.dy - b.labelDy) * k;
            if (dx !== b.labelDx)
                b.labelDx = dx;
            if (dy !== b.labelDy)
                b.labelDy = dy;
            gliding = gliding || dx !== o.dx || dy !== o.dy;
        });
        _labelPlaces = places;
        return gliding;
    }

    function step(dt) {
        const s = scene;
        dt = Math.min(dt, 1 / 30);
        // Effects clock (charge glow and beam, comet, earbuds, gauge, scan):
        // effects are plain bindings on it, never looping QML animations
        s.fxTime += dt;
        // Time-driven motion (orbits, float, twinkles) only while awake: asleep,
        // the targets hold still so the bodies can settle and the loop stops.
        const timeDriven = s.motion && s.awake;
        if (timeDriven) {
            s.clock += dt;
            s.orbitTime += dt;
            s.holeSpin += dt * (0.32 + 1.8 * s.holeFeed);
        }
        centre.advance(dt, timeDriven);
        ghost.advance(dt);
        const geo = centre.sunGeometry();

        const all = [];
        for (let i = 0; i < repeater.count; i++) {
            const b = repeater.itemAt(i);
            if (b)
                all.push(b);
        }

        // Slot assignment: connected ring and outer field, both address-sorted for stability
        // (the members of a Listen together group leave the ring for the centre)
        const inner = all.filter(b => b.inSlot && !b.leaving && !centre.holds(b)).sort((a, b) => a.address < b.address ? -1 : 1);
        const outer = all.filter(b => !b.inSlot && !b.leaving && !b.swallowing).concat([physics._hole]).sort((a, b) => a.homeHash - b.homeHash);
        // Slot 0 starts on the side (depth 0), not straight behind the host: a lone
        // device parked there at orbitTime 0 (a fresh CC tile, Reduce motion, an
        // idle desktop) hid behind the core and its charging beam had no length
        const innerPhase = s.orbitTime * 0.11;
        const outerPhase = s.orbitTime * 0.018 - Math.PI / 2;
        // The group is a planet of the host's ring too (Fedora's view): it keeps
        // its slot, a gap in the ring, while it has the centre, so the ring does
        // not reshuffle when it steps back. The ghost group that proposes one takes
        // that same slot, so a click lands where it was.
        if (centre.grouped) {
            inner.unshift(centre);
            centre.place(Physics.ringSlot(geo, 0, inner.length, innerPhase));
        } else if (ghost.shown) {
            inner.unshift(ghost);
            ghost.place(Physics.ringSlot(geo, 0, inner.length, innerPhase));
        }
        const amp = timeDriven ? (s.dragBody ? 7 : 3.5) : 0;

        let moving = !!s.dragBody || centre.travelling || ghost.fading;
        let maxLag = 0;     // px, farthest any body is from where it should be
        for (const b of all) {
            if (!b.spawned) {
                _spawn(b, geo, Physics.beltAngle(outer.indexOf(b), outer.length, outerPhase, b.homeHash));
                if (!b.spawned)
                    continue;
            }
            // The signal glides to its new value (about 0.9 s, as the old
            // Behavior did); with Reduce motion it is put there at once
            const ds = b.signalTarget - b.signal;
            if (!s.motion || Math.abs(ds) < 0.002) {
                b.signal = b.signalTarget;
            } else {
                b.signal += ds * Math.min(1, dt * 4);
                moving = true;
            }
            const held = centre.target(b, dt);
            const t = _target(b, all, geo, inner, outer, innerPhase, outerPhase, amp, held);
            if (t.snap) {
                // Reduce motion: the group's members are put in place, not flown there
                b.px = t.x;
                b.py = t.y;
                b.vx = b.vy = 0;
            } else
                Physics.spring(b, t.x, t.y, t.k, t.zeta, dt);
            // The group's own voyage (and the system's with it) is not a
            // gesture's aftermath: no display-synced frames for it
            if (!b.dragging && !held && !centre.travelling)
                maxLag = Math.max(maxLag, Math.hypot(t.x - b.px, t.y - b.py));
            moving = centre.size(b, dt) || moving || Physics.moving(b, t.x, t.y);
        }

        // The black hole: an outer-belt slot, floating like the others
        const h = physics._hole;
        const slot = Physics.beltSlot(geo, outer.indexOf(h), outer.length, outerPhase, h.homeHash, Physics.beltRadius(geo, 0.2), s.clock, amp);
        if (!h.spawned) {
            h.px = slot.x;
            h.py = slot.y;
            h.spawned = true;
        }
        Physics.spring(h, slot.x, slot.y, s.motion ? 70 : 120, s.motion ? 0.58 : 1, dt);
        s.holeX = h.px;
        s.holeY = h.py;
        moving = moving || Physics.moving(h, slot.x, slot.y);
        moving = _spreadLabels(all, dt) || moving;

        // A body far from its place (released, snapping, flying to a card)
        // switches to display-synced frames; back to the timer after 0.25 s
        // with every body tracking its place (a few px of lag while orbiting,
        // whatever the orbit speed or the view size)
        if (maxLag > 24)
            kick();
        else if (_lively && !s.dragBody && maxLag < 6) {
            _calmFor += dt;
            if (_calmFor > 0.25)
                _lively = false;
        } else
            _calmFor = 0;

        // Visible effects keep the steps coming: a comet while connecting (even
        // with Reduce motion, it is the progress indicator), the rest only
        // with motion on. The radar's flown hero is a focusBody too, but its card
        // has no effect on the effects clock: only the device's own detail card
        // (detailOpen) does, so an open radar lets the scene settle.
        let fx = false, comet = false;
        if (s.awake) {
            fx = (s.discovering || s.detailOpen) && s.motion;
            for (const b of all)
                if (b.charging && s.motion)
                    fx = true;
        }
        // The comet is checked whenever the scene can be seen, not only while
        // awake: on the desktop, awake follows the pointer, and a connect
        // pending for up to 25 s froze mid-comet once the pointer left. The
        // list hides the orbit: its row says "Cancel", no frame is drawn for it
        if (s.active && s.visible && s.width > 0 && !s.screenAsleep && !s.covered && !s.listMode) {
            for (const b of all)
                if (b.phase === "connecting")
                    comet = true;
            // After a stop, the scan waves in flight finish their trip, awake
            // or not (a stop while not awake leaves none, OrbitScene)
            fx = fx || (s.scanBusy && !s.discovering && s.motion);
        }
        // Bluetooth turned off or on: its one-shot plays to the end (OrbitOnOff
        // stops it itself if the scene is hidden meanwhile)
        fx = fx || comet || s.onOff.busy;
        const fast = comet || s.detailOpen || centre.travelling || ghost.fading || s.onOff.busy;
        _fxFast = fast;
        // Ambient's slow drift on the desktop with nobody around: bodies move
        // a few px per second, more frames would not show (P123)
        const ambientOnly = s.freezeWhenIdle && !s.interacting && !s.dragBody && !s.focusBody && !fx;
        _ambientOnly = ambientOnly;

        // Sleep when nothing moves and time-driven motion is off
        if (!moving && !timeDriven && !fx) {
            s.settled = true;
            _lively = false;
        }
    }

    FrameAnimation {
        running: physics._stepping && physics._fullRate
        onTriggered: physics.step(frameTime)
    }
    Timer {
        interval: physics._fxFast ? 16 : (physics._ambientOnly ? 50 : 33)
        repeat: true
        running: physics._stepping && !physics._fullRate
        property double last: 0
        onRunningChanged: last = Date.now()
        onTriggered: {
            const t = Date.now();
            physics.step((t - last) / 1000);
            last = t;
        }
    }
}
