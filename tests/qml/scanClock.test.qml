import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "components/scene/ScanWave.js" as ScanWave
import "mock"
import "mock/Devices.js" as Devices
import "mock/State.js" as State

// Test of the scan waves' clock on the real scene (OrbitState, OrbitPhysics):
// discovery stamps when it started and stopped on the effects clock; after a
// stop the waves in flight finish their trip even on the desktop widget once
// the pointer has left (not awake), then the clock rests; a stop once the
// pointer has left mid-scan (the waves stood frozen) leaves none in flight
// and nothing rings, the clock stays asleep; with Reduce motion
// nothing is left in flight, only the still sphere while scanning, and no
// wave shows up when motion comes back.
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
        freezeWhenIdle: true
        interacting: true
        previewDevices: Devices.list(false, 0)
        audioRoute: route
    }

    Tally {
        id: tally
    }

    Component.onCompleted: PluginService.globalVars = State.globals("orbit", Date.now())

    property real fx0: 0
    property real pingAt: 0
    property var steps: [() => {}, () => {
            tally.check("never scanned: no wave", [scene.scanBusy, scene.scanFrom], [false, -10]);
            h.fx0 = scene.fxTime;
            BluetoothService.discovering = true;
            tally.check("discovery starts: stamped on the effects clock, waves run with no end", [scene.scanFrom, scene.scanUntil, scene.scanBusy], [h.fx0, Infinity, true]);
        }, () => {
            tally.check("scanning: the effects clock runs (about 1 s)", scene.fxTime - h.fx0 > 0.8, true);
            BluetoothService.discovering = false;
            tally.check("discovery stops: stamped, the waves in flight go on", [scene.scanTo, scene.scanUntil, scene.scanBusy], [scene.fxTime, scene.fxTime, true]);
            // The pointer leaves the desktop widget: not awake any more
            scene.interacting = false;
            h.fx0 = scene.fxTime;
        }, () => {
            tally.check("stopped, pointer away: not awake", scene.awake, false);
            tally.check("stopped, pointer away: the waves' clock goes on (about 1 s)", scene.fxTime - h.fx0 > 0.8, true);
        }, () => {}, () => {}, () => {}, () => {
            // The last wave was born before the stop: LIFE + TAIL (4.1 s) after it at most
            tally.check("the last wave and its echoes are over", scene.scanBusy, false);
            h.fx0 = scene.fxTime;
        }, () => {
            tally.check("then the effects clock rests", scene.fxTime, h.fx0);
            BluetoothService.discovering = true;
        }, () => {
            // The pointer leaves mid-scan: the waves stand frozen by the core
            scene.interacting = false;
        }, () => {
            tally.check("pointer away mid-scan: not awake", scene.awake, false);
            h.fx0 = scene.fxTime;
            h.pingAt = scene.scanPingAt;
            BluetoothService.discovering = false;
            tally.check("stopped while not awake: no wave left in flight", [scene.scanTo, scene.scanBusy], [scene.scanFrom, false]);
        }, () => {
            tally.check("stopped while not awake: the clock stays asleep, nothing rings", [scene.fxTime - h.fx0 < 0.1, scene.scanPingAt], [true, h.pingAt]);
            SettingsData.reduceMotion = true;
            scene.interacting = true;
            BluetoothService.discovering = true;
        }, () => {
            tally.check("Reduce motion, scanning: busy (the still sphere)", scene.scanBusy, true);
            BluetoothService.discovering = false;
            tally.check("Reduce motion, stopped: nothing is left in flight", scene.scanBusy, false);
            SettingsData.reduceMotion = false;
            tally.check("motion back: no wave born under Reduce motion flies", scene.scanBusy, false);
            tally.check("the contract: one wave every 1.3 s", ScanWave.EVERY, 1.3);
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
