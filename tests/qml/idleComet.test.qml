import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices
import "mock/State.js" as State

// Test that the connecting comet keeps going on the desktop widget once the
// pointer has left. There, `awake` follows the pointer, and the comet was
// only looked for while awake: a connect pending for up to 25 s froze
// mid-comet (fxTime stopped) as soon as the pointer moved away. The real
// scene, as the desktop widget runs it (Ambient off, nobody pointing).
// Run with tests/qml/run.sh.
Item {
    id: h
    width: 440
    height: 300

    FakeRoute {
        id: route
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        freezeWhenIdle: true
        interacting: false
        previewDevices: Devices.list(false, 0)
        audioRoute: route
    }

    Tally {
        id: tally
    }

    // A device body not connected: the item with `phase` and `inSlot`
    function idleBody(item) {
        for (const child of item.children) {
            if ("phase" in child && "inSlot" in child && !child.connected)
                return child;
            const found = idleBody(child);
            if (found)
                return found;
        }
        return null;
    }

    Component.onCompleted: PluginService.globalVars = State.globals("orbit", Date.now())

    property real fx0: 0
    property var b: null
    property var steps: [() => {}, () => {}, () => {}, () => {
            tally.check("desktop, pointer away: not awake", scene.awake, false);
            h.fx0 = scene.fxTime;
        }, () => {
            tally.check("nothing pending: the effects clock rests", scene.fxTime, h.fx0);
            h.b = h.idleBody(scene.world);
            h.b.phase = "connecting";
            scene.wake();
        }, () => {
            h.fx0 = scene.fxTime;
        }, () => {
            const ran = scene.fxTime - h.fx0;
            tally.check("connecting, pointer away: still not awake", scene.awake, false);
            tally.check("connecting, pointer away: the comet's clock goes on (about 1 s)", ran > 0.8, true);
            print("     (fxTime advanced " + ran.toFixed(2) + " s)");
            h.b.phase = "idle";
            tally.finish();
        }]
    property int i: 0
    Timer {
        interval: 1000
        repeat: true
        // The first steps let the scene settle: spawning, signal glides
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
