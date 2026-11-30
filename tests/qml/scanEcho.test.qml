import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "components/scene/ScanWave.js" as ScanWave
import "mock"
import "mock/Devices.js" as Devices
import "mock/State.js" as State

// Test of the devices' radar echo (ScanEcho) and of the scan's ping on the
// real scene: while discovering, every device answers, on the ring and out on
// the belt (the sphere reaches past the farthest slot); the ping rings once per
// wave, from the first device it reaches, and only for a wave born before the
// stop; with Reduce motion no echo exists and nothing rings; with nothing
// around, a scan is silent; a desktop widget rings only under the pointer.
// A ping is the scene's scanPingAt moving (it plays the sound in the same step).
// Run with tests/qml/run.sh.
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
        previewDevices: Devices.list(false, 0)
        audioRoute: route
    }

    Tally {
        id: tally
    }

    Component.onCompleted: PluginService.globalVars = State.globals("orbit", Date.now())

    // An item of a body by its objectName, wherever it sits
    function named(item, name) {
        for (const child of item.children) {
            if (child.objectName === name)
                return child;
            const found = named(child, name);
            if (found)
                return found;
        }
        return null;
    }
    function bodies() {
        return scene.world.bodyList().filter(b => b.address && !b.leaving);
    }

    // The pings heard, and each body's brightest echo and farthest unclamped reach
    property var pings: []
    property var peak: ({})
    property var reach: ({})
    Connections {
        target: scene
        function onScanPingAtChanged() {
            h.pings = h.pings.concat([scene.scanPingAt]);
        }
    }
    Timer {
        id: watch
        interval: 40
        repeat: true
        onTriggered: {
            const p = Object.assign({}, h.peak), r = Object.assign({}, h.reach);
            for (const b of h.bodies()) {
                const e = h.named(b, "scanEcho");
                p[b.address] = Math.max(p[b.address] ?? 0, e ? e.flash : 0);
                if (e)
                    r[b.address] = Math.max(r[b.address] ?? 0, e.seen);
            }
            h.peak = p;
            h.reach = r;
        }
    }

    property var steps: [() => {}, () => {
            tally.check("no scan: no echo exists", h.bodies().some(b => h.named(b, "scanEcho")), false);
            for (const b of h.bodies())
                print("     " + b.name + (b.inSlot ? " (ring)" : " (belt)"));
            watch.start();
            BluetoothService.discovering = true;
        }, () => {
            tally.check("scanning: every device has its echo", h.bodies().every(b => !!h.named(b, "scanEcho")), true);
        }, () => {}, () => {
            // Stop after three waves (born at 0, 1.3 and 2.6 s)
            BluetoothService.discovering = false;
        }, () => {}, () => {}, () => {}, () => {
            watch.stop();
            for (const b of h.bodies())
                print("     " + b.name + ": reach " + (h.reach[b.address] ?? -1).toFixed(2) + ", brightest echo " + (h.peak[b.address] ?? 0).toFixed(2));
            tally.check("every device flashed, on the ring and on the belt", h.bodies().every(b => h.peak[b.address] > 0.5), true);
            // Unclamped: REACH must clear the farthest belt slot of the default layout
            tally.check("every device sits within the sphere's reach", h.bodies().every(b => h.reach[b.address] <= ScanWave.REACH), true);
            const from = scene.scanFrom;
            tally.check("one ping per wave born before the stop, in order", h.pings.map(p => Math.round((p - from) / ScanWave.EVERY * 100) / 100), [0, 1, 2]);
            h.pings = [];
            SettingsData.reduceMotion = true;
            BluetoothService.discovering = true;
        }, () => {}, () => {
            tally.check("Reduce motion: no echo exists, nothing rings", [h.bodies().some(b => h.named(b, "scanEcho")), h.pings.length], [false, 0]);
            BluetoothService.discovering = false;
            SettingsData.reduceMotion = false;
            // Nothing around: every device goes
            scene.previewDevices = [];
        }, () => {}, () => {
            tally.check("nothing around", h.bodies().length, 0);
            BluetoothService.discovering = true;
        }, () => {}, () => {}, () => {
            tally.check("nothing around: the scan is silent", h.pings.length, 0);
            BluetoothService.discovering = false;
            // Only the view in use rings: discovery is shared by every view
            scene.freezeWhenIdle = true;
            const at = scene.scanPingAt;
            scene.scanEcho(at + 1);
            tally.check("desktop widget, pointer away: nothing rings", scene.scanPingAt, at);
            scene.interacting = true;
            scene.scanEcho(at + 1);
            tally.check("desktop widget, pointer on it: it rings", scene.scanPingAt, at + 1);
            tally.finish();
        }]
    property int i: 0
    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: h.steps[h.i++]()
    }
    Timer {
        interval: 30000
        running: true
        onTriggered: {
            print("FAIL timed out");
            Qt.exit(1);
        }
    }
}
