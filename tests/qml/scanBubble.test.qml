import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "components/scene/ScanWave.js" as ScanWave
import "mock"
import "mock/Devices.js" as Devices
import "mock/State.js" as State

// Test of the scan sphere on the real scene (OrbitWorld, ScanBubble): nothing
// of it exists before a scan; while discovering, its two waves are in flight
// in both halves (behind the devices, and over them) at the same size and
// fade, and the ring glows; a stop lets the waves finish, then it is gone; a
// hidden view has none; with Reduce motion, one still sphere a little past
// the ring, and nothing moves.
// The default offscreen backend is enough: what is tested is what exists and
// its scale and opacity, the look is checked in scripts/preview (live.sh).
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

    // An item of the scene by its objectName, wherever it sits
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
    // A half's bubbles: [wave A, wave B, the still one]
    function bubbles(half) {
        const l = named(scene, half);
        return l && l.item ? Array.from(l.item.children) : [];
    }
    function shown(half) {
        return bubbles(half).map(b => b.visible);
    }
    function glow() {
        return named(scene, "scanGlow");
    }

    property var steps: [() => {}, () => {
            tally.check("no scan: neither half exists, the ring does not glow", [named(scene, "scanBack").active, named(scene, "scanFront").active, glow().visible], [false, false, false]);
            BluetoothService.discovering = true;
        }, () => {
            // 1 s in: wave A only (B is born at 1.3 s)
            tally.check("1 s into the scan: both halves, wave A in flight, B not yet, no still sphere", [shown("scanBack"), shown("scanFront")], [[true, false, false], [true, false, false]]);
        }, () => {
            const back = bubbles("scanBack"), front = bubbles("scanFront");
            tally.check("2 s in: both waves in flight", shown("scanBack"), [true, true, false]);
            tally.check("the older wave is the bigger one, both between the core's edge and REACH", [back[0].size > back[1].size, back[1].size > ScanWave.start(scene.coreSize, scene.rx * scene.innerNorm), back[0].size < ScanWave.REACH], [true, true, true]);
            tally.check("the front half is the same waves (size and fade)", [front[0].size === back[0].size, front[1].opacity === back[1].opacity], [true, true]);
            tally.check("the ring glows", glow().opacity > 0.9, true);
            BluetoothService.discovering = false;
        }, () => {
            tally.check("1 s after the stop: the waves in flight go on", [named(scene, "scanBack").active, bubbles("scanBack").some(b => b.visible)], [true, true]);
            tally.check("and the ring's glow has faded", glow().opacity < 0.05, true);
        }, () => {}, () => {}, () => {}, () => {
            tally.check("5 s after the stop: the sphere is gone", [named(scene, "scanBack").active, named(scene, "scanFront").active], [false, false]);
            BluetoothService.discovering = true;
            scene.active = false;
        }, () => {
            tally.check("a hidden view has no sphere", [named(scene, "scanBack").active, named(scene, "scanFront").active], [false, false]);
            BluetoothService.discovering = false;
            scene.active = true;
            SettingsData.reduceMotion = true;
            BluetoothService.discovering = true;
        }, () => {
            const still = bubbles("scanBack")[2];
            tally.check("Reduce motion: only the still sphere, in both halves", [shown("scanBack"), shown("scanFront")], [[false, false, true], [false, false, true]]);
            tally.check("a little past the ring, pale", [still.size, still.opacity], [ScanWave.STILL, 0.14]);
            tally.check("and the ring glows, still", glow().opacity, 1);
            BluetoothService.discovering = false;
        }, () => {
            tally.check("Reduce motion, stopped: nothing is left", named(scene, "scanBack").active, false);
            SettingsData.reduceMotion = false;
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
