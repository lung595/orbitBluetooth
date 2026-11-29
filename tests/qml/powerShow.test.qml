import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices

// Test of what Bluetooth's power shows (OnOff.js, OrbitOnOff): off, every
// device spirals into the core and is gone once the implosion ends, the sky
// dims and the paired devices come back as dashed ghosts; on, the devices are
// thrown out of the core at the burst, the ghosts go and the sky is whole
// again. With Reduce motion it is all at once. The real scene with made-up
// devices (5 of 7 paired). Run with tests/qml/run.sh.
Item {
    id: h
    width: 520
    height: 440

    FakeRoute {
        id: route
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        // Nobody around: the clock is off, so the scene can settle while off
        freezeWhenIdle: true
        previewDevices: Devices.list(false, 0)
        audioRoute: route
    }

    Tally {
        id: tally
    }

    function find(item, test) {
        if (test(item))
            return item;
        for (const c of item.children) {
            const f = find(c, test);
            if (f)
                return f;
        }
        return null;
    }
    function all(item, test) {
        return (test(item) ? [item] : []).concat(...item.children.map(c => all(c, test)));
    }
    function bodies() {
        const r = scene.world.bodies;
        return Array.from({
            length: r.count
        }, (_, i) => r.itemAt(i)).filter(b => b);
    }
    function fromCore(b) {
        return Math.hypot(b.px - scene.centre.host.x, b.py - scene.centre.host.y);
    }
    function ghosts() {
        return find(scene, i => i.hasOwnProperty("known") && i.hasOwnProperty("signal") && i.hasOwnProperty("phase"));
    }
    function stars() {
        return find(scene, i => i.hasOwnProperty("shootingStars")).opacity;
    }
    function round(v) {
        return Math.round(v * 100) / 100;
    }

    property var startDist: ({})
    // Where each body was born for the big bang, and when
    property var births: []
    function watchBirths(index, item) {
        item.spawnedChanged.connect(() => {
            if (item.spawned)
                h.births.push({
                    "d": h.fromCore(item),
                    "t": scene.onOff.t
                });
        });
    }

    readonly property var steps: [
        {
            "then": 3000,
            "run": () => {
                SettingsData.reduceMotion = false;
            }
        },
        {
            "then": 800,
            "run": () => {
                const all = h.bodies();
                tally.check("on: seven devices, no ghosts, full stars", [all.length, h.ghosts(), h.stars()], [7, null, 1]);
                for (const b of all)
                    h.startDist[b.address] = h.fromCore(b);
                BluetoothService.enabled = false;
                tally.check("off: the implosion, every device falls in", [scene.onOff.phase, h.bodies().every(b => b.imploding)], ["implode", true]);
            }
        },
        {
            "then": 800,
            "run": () => {
                const all = h.bodies();
                tally.check("0.8 s in: every device is still there...", all.length, 7);
                tally.check("...nearer the core than it was", all.filter(b => h.fromCore(b) < h.startDist[b.address] * 0.5).length, 7);
                tally.check("...and swallowed or on its way", all.every(b => b.implode < 1), true);
                tally.check("the stars are dimming", h.stars() < 1 && h.stars() > 0.55, true);
            }
        },
        {
            "then": 2400,
            "run": () => {
                tally.check("1.6 s in: none left", h.bodies().length, 0);
                const g = h.ghosts();
                tally.check("the five paired devices are ghosts", [g?.known.length, g?.opacity], [5, 1]);
                tally.check("each one a dashed outline", h.all(g, i => i.hasOwnProperty("corner") && i.hasOwnProperty("ink")).filter(o => o.visible).length, 5);
                tally.check("the stars rest at 55 %", round(h.stars()), 0.55);
                tally.check("the core is cold and whole", [scene.onOff.cold, scene.onOff.coreScale], [1, 1]);
            }
        },
        {
            "then": 400,
            "run": () => {
                tally.check("off and at rest: the scene settles", scene.settled, true);
                scene.world.bodies.itemAdded.connect(h.watchBirths);
                BluetoothService.enabled = true;
                tally.check("on: the big bang", scene.onOff.phase, "bang");
            }
        },
        {
            "then": 1300,
            "run": () => {
                tally.check("every device is born in the core...", [h.births.length, h.births.every(b => b.d < 1)], [7, true]);
                tally.check("...at the burst, not before", h.births.every(b => b.t >= 0.18), true);
                tally.check("the ghosts are gone", h.ghosts(), null);
                scene.world.bodies.itemAdded.disconnect(h.watchBirths);
            }
        },
        {
            "then": 600,
            "run": () => {
                tally.check("after the bang: the stars are whole, the devices back out on the orbit", [scene.onOff.busy, h.stars(), h.bodies().every(b => h.fromCore(b) > 30)], [false, 1, true]);
                SettingsData.reduceMotion = true;
                BluetoothService.enabled = false;
                tally.check("Reduce motion: no implosion, the ghosts and the dim sky at once", [scene.onOff.phase, h.ghosts()?.opacity, round(h.stars())], ["", 1, 0.55]);
            }
        },
        {
            "then": 0,
            "run": () => {
                tally.check("Reduce motion: the devices are gone", h.bodies().length, 0);
                BluetoothService.enabled = true;
                tally.check("Reduce motion: on at once", [scene.onOff.phase, h.ghosts(), h.stars(), h.bodies().length], ["", null, 1, 7]);
            }
        }
    ]
    property int at: 0
    Timer {
        id: clock
        onTriggered: h.next()
    }
    function next() {
        if (at >= steps.length) {
            tally.finish();
            return;
        }
        const step = steps[at++];
        step.run();
        clock.interval = Math.max(1, step.then);
        clock.start();
    }
    Component.onCompleted: Qt.callLater(next)
}
