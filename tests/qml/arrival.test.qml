import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices

// Test of a device's arrival (3.0): one found while the view scans flies in
// from beyond the edge with a tail and wears a "new" dot, which goes after
// its time (10 s, shortened here) or once it is paired; the devices around
// when the view opened, one shown again from the black hole, one found
// again after BlueZ forgot it and, with Reduce motion, the flight itself are
// left out (the dot still shows then).
// The real scene, made-up devices; settings writes reload the preferences
// at once, as DMS does. Run with tests/qml/run.sh.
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
        // Five, so the new ones stay under the 8 devices shown
        previewDevices: Devices.list(false, 0).slice(0, 5)
        audioRoute: route
    }
    Tally {
        id: tally
    }
    Connections {
        target: PluginService
        function onSavedChanged() {
            SettingsData.pluginSettings = Object.assign({}, SettingsData.pluginSettings, PluginService.saved);
            PluginService.pluginDataChanged("orbitBluetooth");
        }
    }

    readonly property string around: "6C:4A:85:9E:03:21"     // AirPods Pro, unpaired, there at opening
    readonly property string inHole: "F0:65:AE:31:9C:40"     // Galaxy Buds3, hidden at opening
    readonly property string buds: "02:00:00:00:30:01"
    readonly property string speaker: "02:00:00:00:30:02"
    readonly property string headset: "02:00:00:00:30:03"

    function find(from, test) {
        for (const item of from.children) {
            if (test(item))
                return item;
            const inside = find(item, test);
            if (inside)
                return inside;
        }
        return null;
    }
    function body(address) {
        return scene.world.bodyList().find(b => b.address === address);
    }
    function fx(b) {
        return find(b, i => i.fresh !== undefined && i.flying !== undefined);
    }
    function part(b, name) {
        return find(b, i => i.objectName === name);
    }
    // Where a body is, in ring radii (1: on the ring's ellipse)
    function reach(b) {
        return Math.hypot((b.px - scene.cx) / scene.rx, (b.py - scene.cy) / scene.ry);
    }
    // Its angle around the center, on the ring's ellipse
    function angle(b) {
        return Math.atan2((b.py - scene.cy) / scene.ry, (b.px - scene.cx) / scene.rx);
    }
    // How far apart two angles are, in radians (0..π)
    function apart(a, b) {
        return Math.abs(Math.atan2(Math.sin(a - b), Math.cos(a - b)));
    }
    // Where each watched body was put when it first showed, and at what angle
    property var spawnedAt: ({})
    property var spawnAngle: ({})
    property var watched: null
    Connections {
        target: h.watched
        function onSpawnedChanged() {
            const next = Object.assign({}, h.spawnedAt);
            next[h.watched.address] = h.reach(h.watched);
            h.spawnedAt = next;
            h.spawnAngle[h.watched.address] = h.angle(h.watched);
        }
    }
    function add(device) {
        scene.previewDevices = scene.previewDevices.concat([device]);
        scene.refresh();
        watch(device.address);
    }
    // Watch a new body before its first step, its "new" time shortened to 3 s
    function watch(address) {
        const b = body(address);
        watched = b;
        for (const r of fx(b).resources)
            if (r.interval === 10000)
                r.interval = 3000;
    }

    readonly property var steps: [
        {
            "then": 3300,
            "run": () => {
                BluetoothService.discovering = true;
                scene.prefs.setHidden(h.inHole, "Galaxy Buds3", true);
                scene.refresh();
            }
        },
        {
            "then": 120,
            "run": () => {
                tally.check("a device around at opening has no dot", h.part(h.body(h.around), "arrivalDot").visible, false);
                h.add(Devices.make(h.buds, "Pulse Buds", "audio-headset", false, false, 0));
            }
        },
        {
            "then": 2280,
            "run": () => {
                const b = h.body(h.buds);
                tally.check("found while scanning: it starts beyond the edge", h.spawnedAt[h.buds] > 1.8, true);
                tally.check("its tail shows as it flies in", h.part(b, "arrivalTail").visible, true);
                tally.check("the dot shows", h.part(b, "arrivalDot").visible, true);
            }
        },
        {
            "then": 900,
            "run": () => {
                const b = h.body(h.buds);
                tally.check("about 2 s later it has come in", h.reach(b) < 1.5, true);
                tally.check("straight onto its place: it came in on that side", h.apart(h.spawnAngle[h.buds], h.angle(b)) < 0.35, true);
                tally.check("and the tail is gone", h.part(b, "arrivalTail").visible, false);
                tally.check("the dot is still on", h.part(b, "arrivalDot").visible, true);
            }
        },
        {
            "then": 200,
            "run": () => {
                tally.check("after its time the dot goes", h.part(h.body(h.buds), "arrivalDot").visible, false);
                h.add(Devices.make(h.headset, "Studio Headset", "audio-headphones", false, false, 0));
            }
        },
        {
            "then": 100,
            "run": () => {
                tally.check("another new device has its dot", h.part(h.body(h.headset), "arrivalDot").visible, true);
                scene.previewDevices = scene.previewDevices.map(d => d.address === h.headset ? Object.assign({}, d, {
                            "paired": true,
                            "bonded": true
                        }) : d);
                scene.refresh();
            }
        },
        {
            "then": 300,
            "run": () => {
                tally.check("paired: its dot goes", h.part(h.body(h.headset), "arrivalDot").visible, false);
                scene.unhide(h.inHole);
                h.watch(h.inHole);
            }
        },
        {
            "then": 100,
            "run": () => {
                const b = h.body(h.inHole);
                tally.check("shown again from the black hole: it pops from there", h.spawnedAt[h.inHole] < 1.4, true);
                tally.check("with no tail and no dot", [h.part(b, "arrivalTail").visible, h.part(b, "arrivalDot").visible], [false, false]);
                SettingsData.reduceMotion = true;
                h.add(Devices.make(h.speaker, "Pocket Speaker", "audio-speakers", false, false, 0));
            }
        },
        {
            "then": 1200,
            "run": () => {
                const b = h.body(h.speaker);
                tally.check("Reduce motion: it starts where the others do", h.spawnedAt[h.speaker] < 1.4, true);
                tally.check("with no tail, but the dot", [h.part(b, "arrivalTail").visible, h.part(b, "arrivalDot").visible], [false, true]);
                // BlueZ forgets an unpaired device a while after it was found
                SettingsData.reduceMotion = false;
                scene.previewDevices = scene.previewDevices.filter(d => d.address !== h.buds);
                scene.refresh();
            }
        },
        {
            "then": 100,
            "run": () => {
                tally.check("forgotten by BlueZ: its body goes", h.body(h.buds) === undefined, true);
                h.add(Devices.make(h.buds, "Pulse Buds", "audio-headset", false, false, 0));
            }
        },
        {
            "then": 0,
            "run": () => {
                const b = h.body(h.buds);
                tally.check("found again: not news, it starts where the others do", h.spawnedAt[h.buds] < 1.4, true);
                tally.check("with no tail and no dot", [h.part(b, "arrivalTail").visible, h.part(b, "arrivalDot").visible], [false, false]);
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
